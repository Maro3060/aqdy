import os
import uuid
import tempfile
from werkzeug.datastructures import FileStorage

from app.core.db import session as db
from app.features.chat.models import Job
from app.features.chat.services.notification_service import add_notification, send_to_user

class JobRunner:
    # In-memory fallback
    _jobs = {}

    @classmethod
    def create_job(cls, user_id: str, chat_id: str, message_id: str, kind: str) -> Job:
        job = Job(user_id=user_id, chat_id=chat_id, message_id=message_id, kind=kind)
        db.add(job)
        db.commit()
        cls._jobs[str(job.id)] = job
        return job

    @classmethod
    def update_job_status(cls, job_id: str, status: str, error_code: str = None):
        job = db.get(Job, job_id)
        if job:
            job.status = status
            job.error_code = error_code
            db.commit()
            cls._jobs[job_id] = job
            
            # Notify user on completion or failure
            if status in ["completed", "failed"]:
                notification_id = add_notification(job.user_id, "analysis_done" if status == "completed" else "analysis_failed", str(job.chat_id))
                send_to_user(job.user_id, {"chat_id": str(job.chat_id), "notification_id": notification_id})
        elif job_id in cls._jobs:
            # Fallback
            job = cls._jobs[job_id]
            job.status = status
            job.error_code = error_code

class FileValidationError(ValueError):
    pass

class FilesService:
    ALLOWED_MAGIC = {
        b'\xff\xd8\xff': 'image/jpeg',
        b'\x89PNG\r\n\x1a\n': 'image/png',
        b'%PDF': 'application/pdf',
        b'\x00\x00\x00 ftypheic': 'image/heic',
        b'\x00\x00\x00\x18ftypheic': 'image/heic',
        b'\x00\x00\x00\x1cftypheic': 'image/heic',
        b'\x00\x00\x00\x20ftypheic': 'image/heic',
    }

    MAX_FILE_SIZE = 25 * 1024 * 1024  # 25 MB limit
    MAX_FILES_COUNT = 10

    @classmethod
    def validate_and_save_file(cls, file: FileStorage) -> str:
        if not file or not file.filename:
            raise FileValidationError("Invalid file or filename")

        # Read first 32 bytes for magic number check
        header = file.stream.read(32)
        file.stream.seek(0)

        matched = False
        for magic, _ in cls.ALLOWED_MAGIC.items():
            if header.startswith(magic):
                matched = True
                break

        # Additional check for HEIC/HEIF variations
        if not matched and len(header) >= 12 and header[4:8] == b'ftyp':
            ftype = header[8:12]
            if ftype in (b'heic', b'heix', b'mif1', b'msf1'):
                matched = True

        if not matched:
            raise FileValidationError("Unsupported file type. Only JPG, PNG, HEIC, and PDF are allowed.")

        # Check size
        file.stream.seek(0, os.SEEK_END)
        size = file.stream.tell()
        file.stream.seek(0)

        if size > cls.MAX_FILE_SIZE:
            raise FileValidationError("File size exceeds the 25MB limit.")

        # Save to temp folder
        temp_dir = tempfile.gettempdir()
        filename = f"{uuid.uuid4()}_{file.filename}"
        file_path = os.path.join(temp_dir, filename)
        file.save(file_path)

        return file_path

    @staticmethod
    def cleanup_file(file_path: str):
        if file_path and os.path.exists(file_path):
            try:
                os.remove(file_path)
            except Exception:
                pass
