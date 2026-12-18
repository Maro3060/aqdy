import os
import uuid
import tempfile
from sqlalchemy import select
from werkzeug.datastructures import FileStorage

from app.core.db import session as db
from app.features.chat.models import Chat, Job, Message, Analysis
from app.features.chat.services.notification_service import add_notification, send_to_user
from app.features.chat.gemini_service import GeminiService


class JobRunner:
    # In-memory fallback
    _jobs = {}

    @classmethod
    def create_job(cls, user_id: str, chat_id: str, message_id: str, kind: str, file_paths: str | None = None) -> Job:
        job = Job(user_id=user_id, chat_id=chat_id, message_id=message_id, kind=kind, file_paths=file_paths)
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

    @classmethod
    def run_job(cls, job_id: str, gemini_service: GeminiService) -> None:
        """Execute a queued job. Synchronous for now; the Render worker calls this."""
        job = db.get(Job, job_id)
        if not job:
            return

        if job.kind == "follow_up":
            cls._run_follow_up(job, gemini_service)
        elif job.kind == "analysis":
            cls._run_analysis(job, gemini_service)

    @classmethod
    def _run_analysis(cls, job, gemini_service: GeminiService) -> None:
        """Run an analysis job: call Gemini, store Analysis, save assistant Message, cleanup temp files."""
        message = db.get(Message, job.message_id)
        if not message:
            cls.update_job_status(str(job.id), "failed", "message_not_found")
            return

        # Parse file_paths from the job (comma-separated).
        file_paths = job.file_paths.split(",") if job.file_paths else []

        try:
            result = gemini_service.analyze_contract(file_paths, message.text or "")
        except Exception:
            cls.update_job_status(str(job.id), "failed", "ai_failed")
            # Cleanup temp files even on failure.
            cls._cleanup_files(job.file_paths)
            return

        # Store the Analysis row.
        analysis = Analysis(
            chat_id=job.chat_id,
            message_id=job.message_id,
            schema_version=str(result.get("schema_version", 1)),
            prompt_version=result.get("prompt_version", ""),
            data=result,
            risk_level=result.get("risk_level"),
            contract_type=result.get("contract_type"),
        )
        db.add(analysis)
        db.flush()

        # Save assistant message with the explanation Markdown.
        assistant = Message(
            chat_id=job.chat_id,
            role="assistant",
            kind="analysis",
            text=result.get("explanation_md", ""),
        )
        db.add(assistant)
        db.commit()

        # Cleanup temp files after the job ends.
        cls._cleanup_files(job.file_paths)

        cls.update_job_status(str(job.id), "completed")

    @classmethod
    def _run_follow_up(cls, job, gemini_service: GeminiService) -> None:
        """Run a follow-up job: load Analysis + history, call follow_up, save assistant Message."""
        chat = db.get(Chat, job.chat_id)
        if not chat:
            cls.update_job_status(str(job.id), "failed", "chat_not_found")
            return

        user_message = db.get(Message, job.message_id)
        if not user_message:
            cls.update_job_status(str(job.id), "failed", "message_not_found")
            return

        # Latest stored analysis for this chat.
        analysis = db.execute(
            select(Analysis)
            .where(Analysis.chat_id == chat.id)
            .order_by(Analysis.created_at.desc())
        ).scalars().first()
        if not analysis:
            cls.update_job_status(str(job.id), "failed", "no_analysis")
            return

        # Recent chat history up to and including this user message.
        history = db.execute(
            select(Message)
            .where(Message.chat_id == chat.id, Message.created_at <= user_message.created_at)
            .order_by(Message.created_at.asc())
        ).scalars().all()
        chat_history = [{"role": m.role, "content": m.text or ""} for m in history]

        try:
            markdown = gemini_service.follow_up(
                analysis.data, chat_history, user_message.text or ""
            )
        except Exception:
            cls.update_job_status(str(job.id), "failed", "ai_failed")
            return

        assistant = Message(
            chat_id=chat.id,
            role="assistant",
            kind="follow_up",
            text=markdown,
        )
        db.add(assistant)
        db.commit()

        cls.update_job_status(str(job.id), "completed")

    @staticmethod
    def _cleanup_files(file_paths: str | None) -> None:
        """Delete temp files referenced by a job (comma-separated paths)."""
        if not file_paths:
            return
        from app.features.chat.services import FilesService
        for path in file_paths.split(","):
            path = path.strip()
            if path:
                FilesService.cleanup_file(path)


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
