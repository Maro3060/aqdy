import uuid
from flask import Blueprint, request, Response, jsonify, g
import json
import time

from sqlalchemy import select

from app.core.auth import require_auth
from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Chat, Message, Job
from app.features.chat.services import FilesService, FileValidationError, JobRunner
from app.features.chat.gemini_service import GeminiService

bp = Blueprint("chat", __name__)
gemini_service = GeminiService()


def _save_files(files):
    """Validate and save uploads to the temp folder. Saved files are deleted if a later one fails."""
    if len(files) > FilesService.MAX_FILES_COUNT:
        raise ApiError(400, "validation_failed", f"At most {FilesService.MAX_FILES_COUNT} files")
    file_paths = []
    try:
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

    file_paths = _save_files(files)

    chat = Chat(user_id=user_id, title="New Chat")
    session.add(chat)
    session.flush() 
    
    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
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
    file_paths = _save_files(files)

    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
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

def _follow_up_result(chat_id):
    """Find the latest assistant follow-up message produced for a chat."""
    return session.execute(
        select(Message)
        .where(
            Message.chat_id == chat_id,
            Message.role == "assistant",
            Message.kind == "follow_up",
        )
        .order_by(Message.created_at.desc())
    ).scalars().first()


@bp.route("/v1/jobs/<uuid:job_id>/events", methods=["GET"])
@require_auth
def stream_job_events(job_id):
    user_id = g.user_id
    job = session.get(Job, job_id)
    if not job or job.user_id != user_id:
        raise ApiError(404, "not_found", "Job not found")

    def event_stream():
        last_status = None
        while True:
            job = session.get(Job, job_id)
            if not job:
                yield f"data: {json.dumps({'status': 'not_found'})}\n\n"
                break
            status = job.status

            if status != last_status:
                yield f"data: {json.dumps({'status': status})}\n\n"
                last_status = status

            if status == "completed" and job.kind == "follow_up":
                assistant = _follow_up_result(job.chat_id)
                if assistant:
                    text = assistant.text or ""
                    for i in range(0, len(text), 200):
                        chunk = text[i:i + 200]
                        yield f"event: answer\ndata: {json.dumps({'md': chunk})}\n\n"
                    yield f"event: done\ndata: {json.dumps({'message_id': str(assistant.id)})}\n\n"
                break

            if status in ["completed", "failed"]:
                break
            time.sleep(1)

    return Response(event_stream(), mimetype="text/event-stream")
