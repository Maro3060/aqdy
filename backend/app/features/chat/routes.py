import uuid
from flask import Blueprint, request, Response, jsonify, g
import json
import time

from sqlalchemy import select

from app.core.auth import require_auth
from app.core.db import session
from app.features.chat.models import Chat, Message, Job
from app.features.chat.services import FilesService, FileValidationError, JobRunner
from app.features.chat.gemini_service import GeminiService

bp = Blueprint("chat", __name__)
gemini_service = GeminiService()

@bp.route("/v1/chats", methods=["POST"])
@require_auth
def create_chat():
    user_id = g.user_id
    
    text = request.form.get("text")
    files = request.files.getlist("files")
    
    if not files:
        return jsonify({"code": "validation_failed", "message": "A new chat must start with files"}), 400
    
    try:
        file_paths = []
        for file in files:
            path = FilesService.validate_and_save_file(file)
            file_paths.append(path)
    except FileValidationError as e:
        return jsonify({"code": "validation_failed", "message": str(e)}), 400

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

    # Run the analysis job now (C4 successor) instead of leaving it queued forever.
    JobRunner.run_job(str(job.id), gemini_service)

    session.commit()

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
        return jsonify({"code": "not_found", "message": "Chat not found"}), 404
        
    text = request.form.get("text")
    files = request.files.getlist("files")
    
    if not text and not files:
        return jsonify({"code": "validation_failed", "message": "Text or files required"}), 400
        
    kind = "analysis" if files else "follow_up"
    
    file_paths = []
    if files:
        try:
            for file in files:
                path = FilesService.validate_and_save_file(file)
                file_paths.append(path)
        except FileValidationError as e:
            return jsonify({"code": "validation_failed", "message": str(e)}), 400
            
    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
    session.flush()
    
    job = JobRunner.create_job(user_id, str(chat.id), str(message.id), kind)

    # Follow-up is executed inline for now; C4 moves JobRunner.run_job to a background worker.
    if kind == "follow_up":
        JobRunner.run_job(str(job.id), gemini_service)

    session.commit()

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
        return jsonify({"code": "not_found", "message": "Job not found"}), 404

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
