import uuid
from datetime import datetime, timezone
from flask import Blueprint, request, Response, jsonify, g, stream_with_context
import json
import time

from sqlalchemy import select

from app.core.auth import require_auth
from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Analysis, Chat, Message, Job
from app.features.chat.services import FilesService, FileValidationError, JobRunner
from app.features.chat.gemini_service import GeminiService, next_quota_reset
from app.features.me.services.limits import check_and_count

bp = Blueprint("chat", __name__)
gemini_service = GeminiService()


def _save_files(files):
    """Validate and save uploads to the temp folder. Saved files are deleted if a later one fails."""
    if len(files) > FilesService.MAX_FILES_COUNT:
        raise ApiError(400, "validation_failed", f"At most {FilesService.MAX_FILES_COUNT} files")
    file_paths = []
    try:
        FilesService.validate_total_size(files)
        for file in files:
            file_paths.append(FilesService.validate_and_save_file(file))
    except FileValidationError as e:
        for path in file_paths:
            FilesService.cleanup_file(path)
        raise ApiError(e.status, e.code, str(e)) from None
    return file_paths


@bp.route("/v1/chats", methods=["POST"])
@require_auth
def create_chat():
    user_id = g.user_id
    
    text = request.form.get("text")
    files = request.files.getlist("files")
    
    if not files:
        raise ApiError(400, "validation_failed", "A new chat must start with files")

    # Count a scan before queueing the analysis job. Runs inside this request's
    # transaction and does not commit: if anything later fails validation, the
    # count is rolled back at teardown and costs nothing.
    check_and_count(user_id, "scan")

    file_paths = _save_files(files)

    chat = Chat(user_id=user_id)
    session.add(chat)
    session.flush() 
    
    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
    chat.updated_at = datetime.now(timezone.utc)  # bump chat activity on new message
    session.flush()
    
    job = JobRunner.create_job(
        user_id, str(chat.id), str(message.id), "analysis",
        file_paths=",".join(file_paths),
    )

    session.commit()
    JobRunner.start(str(job.id), gemini_service)

    return jsonify({
        "chat_id": str(chat.id),
        "message_id": str(message.id),
        "job_id": str(job.id),
        "kind": "analysis"
    }), 202

@bp.route("/v1/chats/<uuid:chat_id>/messages", methods=["POST"])
@require_auth
def post_message(chat_id):
    user_id = g.user_id
    
    chat = session.get(Chat, chat_id)
    if not chat or chat.user_id != user_id:
        raise ApiError(404, "not_found", "Chat not found")
        
    text = request.form.get("text")
    files = request.files.getlist("files")

    if not text and not files:
        raise ApiError(400, "validation_failed", "Text or files required")

    kind = "analysis" if files else "follow_up"

    # Reject blank/whitespace-only text and text over 4,000 chars before any
    # job is queued. text is None (not sent) is fine: an analysis may start
    # with files and no caption.
    if text is not None and (not text.strip() or len(text) > 4000):
        raise ApiError(400, "validation_failed", "Message text must be between 1 and 4,000 characters")

    # A follow-up needs a stored analysis to talk about. Reject before counting
    # a scan or saving files.
    if kind == "follow_up":
        has_analysis = session.execute(
            select(Analysis).where(Analysis.chat_id == chat.id).limit(1)
        ).scalars().first()
        if not has_analysis:
            raise ApiError(400, "validation_failed", "No analysis found for this chat; start with files first")

    # Count a scan before queueing an analysis job. Follow-ups (no files) do
    # not count. Runs inside this request's transaction and does not commit:
    # if anything later fails validation, the count is rolled back at teardown
    # and costs nothing.
    if kind == "analysis":
        check_and_count(user_id, "scan")

    file_paths = _save_files(files)

    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
    chat.updated_at = datetime.now(timezone.utc)  # bump chat activity on new message
    session.flush()
    
    job = JobRunner.create_job(
        user_id, str(chat.id), str(message.id), kind,
        file_paths=",".join(file_paths) or None,
    )

    session.commit()
    JobRunner.start(str(job.id), gemini_service)

    return jsonify({
        "chat_id": str(chat.id),
        "message_id": str(message.id),
        "job_id": str(job.id),
        "kind": kind
    }), 202

_RISK_FIELDS = (
    "contract_title", "contract_type", "contract_language", "user_side",
    "risk_level", "summary", "parties", "party_balance",
)
_CHUNK = 200


def _sse(event, data):
    return f"event: {event}\ndata: {json.dumps(data, ensure_ascii=False)}\n\n"


def _chunks(text):
    for i in range(0, len(text), _CHUNK):
        yield text[i:i + _CHUNK]


def _ended_job_events(job):
    """Contract events for a job that ended (docs/api-contract.md, job stream)."""
    if job.status == "failed":
        error = {"code": job.error_code or "internal", "message": "Job failed"}
        if job.error_code == "quota_exhausted":
            reset = next_quota_reset(job.updated_at)
            error["retry_at"] = reset.strftime("%Y-%m-%dT%H:%M:%SZ")
        yield _sse("error", error)
        return

    if job.kind == "analysis":
        analysis = session.execute(
            select(Analysis).where(Analysis.message_id == job.result_message_id)
        ).scalars().first() if job.result_message_id else None
        if not analysis:
            yield _sse("error", {"code": "internal", "message": "Analysis not found"})
            return
        data = analysis.data or {}
        yield _sse("risk", {k: data.get(k) for k in _RISK_FIELDS})
        for clause in data.get("flagged_clauses") or []:
            yield _sse("clause", clause)
        yield _sse("key_dates", {"key_dates": data.get("key_dates") or []})
        for chunk in _chunks(data.get("explanation_md") or ""):
            yield _sse("explanation", {"md": chunk})
        yield _sse("done", {"analysis_id": str(analysis.id), "message_id": str(analysis.message_id)})
        return

    assistant = session.get(Message, job.result_message_id) if job.result_message_id else None
    if not assistant:
        yield _sse("error", {"code": "internal", "message": "Answer not found"})
        return
    for chunk in _chunks(assistant.text or ""):
        yield _sse("answer", {"md": chunk})
    yield _sse("done", {"message_id": str(assistant.id)})


@bp.route("/v1/jobs/<uuid:job_id>/events", methods=["GET"])
@require_auth
def stream_job_events(job_id):
    user_id = g.user_id
    job = session.get(Job, job_id)
    if not job or job.user_id != user_id:
        raise ApiError(404, "not_found", "Job not found")

    def event_stream():
        JobRunner.add_subscriber(str(job_id))
        try:
            while True:
                session.expire_all()  # the job runs in another thread: reload, do not reuse cached rows
                job = session.get(Job, job_id)
                if not job:
                    yield _sse("error", {"code": "not_found", "message": "Job not found"})
                    return
                JobRunner.fail_if_stale(job)
                if job.status in ("completed", "failed"):
                    yield from _ended_job_events(job)
                    return
                time.sleep(1)
        finally:
            JobRunner.remove_subscriber(str(job_id))

    # stream_with_context keeps the app context (and its DB session teardown) until the stream ends.
    return Response(stream_with_context(event_stream()), mimetype="text/event-stream")


@bp.route("/v1/chats/<uuid:chat_id>", methods=["GET"])
@require_auth
def get_chat(chat_id):
    user_id = g.user_id
    chat = session.get(Chat, chat_id)
    if not chat or chat.user_id != user_id:
        raise ApiError(404, "not_found", "Chat not found")

    messages = session.execute(
        select(Message)
        .where(Message.chat_id == chat.id)
        .order_by(Message.created_at.asc())
    ).scalars().all()

    # message_id -> analysis_id for analysis-kind messages.
    analysis_rows = session.execute(
        select(Analysis.message_id, Analysis.id)
        .where(Analysis.chat_id == chat.id)
    ).all()
    analysis_by_message = {str(mid): str(aid) for mid, aid in analysis_rows}

    pending_job = session.execute(
        select(Job)
        .where(Job.chat_id == chat.id, Job.status.in_(["queued", "running"]))
        .order_by(Job.created_at.desc())
    ).scalars().first()

    items = []
    for m in messages:
        item = {
            "message_id": str(m.id),
            "role": m.role,
            "text": m.text,
            "file_count": m.file_count,
            "created_at": m.created_at.isoformat(),
        }
        if m.kind == "analysis":
            item["kind"] = "analysis"
            item["analysis_id"] = analysis_by_message.get(str(m.id))
        elif m.kind == "follow_up":
            item["kind"] = "follow_up"
            item["md"] = m.text or ""
        items.append(item)

    return jsonify({
        "chat_id": str(chat.id),
        "title": chat.title,
        "created_at": chat.created_at.isoformat(),
        "messages": items,
        "pending_job_id": str(pending_job.id) if pending_job else None,
    }), 200


@bp.route("/v1/analyses/<uuid:analysis_id>", methods=["GET"])
@require_auth
def get_analysis(analysis_id):
    user_id = g.user_id
    analysis = session.get(Analysis, analysis_id)
    if not analysis:
        raise ApiError(404, "not_found", "Analysis not found")
    chat = session.get(Chat, analysis.chat_id)
    if not chat or chat.user_id != user_id:
        raise ApiError(404, "not_found", "Analysis not found")

    # The stored analysis JSON (analysis-schema.md) plus its ids, per the API contract.
    return jsonify({
        **analysis.data,
        "analysis_id": str(analysis.id),
        "chat_id": str(analysis.chat_id),
        "created_at": analysis.created_at.isoformat(),
    }), 200
