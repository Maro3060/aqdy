import uuid
from flask import Blueprint, request, jsonify
from app.core.db import session
from app.features.chat.models import Chat, Message, Job
from app.features.chat.services import FilesService, FileValidationError

bp = Blueprint("chat", __name__)

@bp.route("/v1/chats", methods=["POST"])
def create_chat():
    # In a real app, we'd get user_id from auth
    user_id = "test-user" 
    
    text = request.form.get("text")
    files = request.files.getlist("files")
    
    if not files:
        return jsonify({"code": "validation_failed", "message": "A new chat must start with files"}), 400
    
    # 1. Validate and save files
    try:
        file_paths = []
        for file in files:
            path = FilesService.validate_and_save_file(file)
            file_paths.append(path)
    except FileValidationError as e:
        return jsonify({"code": "validation_failed", "message": str(e)}), 400

    # 2. Create DB records
    chat = Chat(user_id=user_id, title="New Chat")
    session.add(chat)
    session.flush() # Get chat.id
    
    message = Message(
        chat_id=chat.id,
        role="user",
        text=text,
        file_count=len(file_paths)
    )
    session.add(message)
    session.flush() # Get message.id
    
    job = Job(
        user_id=user_id,
        chat_id=chat.id,
        message_id=message.id,
        kind="analysis"
    )
    session.add(job)
    session.commit()
    
    # 3. Trigger background job (MOCKED/TODO)
    # In reality, we'd push to a queue or start a thread
    
    return jsonify({
        "chat_id": str(chat.id),
        "message_id": str(message.id),
        "job_id": str(job.id),
        "kind": "analysis"
    }), 202

@bp.route("/v1/chats/<uuid:chat_id>/messages", methods=["POST"])
def post_message(chat_id):
    user_id = "test-user"
    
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
    
    job = Job(
        user_id=user_id,
        chat_id=chat.id,
        message_id=message.id,
        kind=kind
    )
    session.add(job)
    session.commit()
    
    return jsonify({
        "chat_id": str(chat.id),
        "message_id": str(message.id),
        "job_id": str(job.id),
        "kind": kind
    }), 202
