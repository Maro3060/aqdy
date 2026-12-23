import os
import uuid
import logging
import tempfile
import threading
from datetime import datetime, timedelta, timezone
from flask import current_app
from sqlalchemy import select, update
from werkzeug.datastructures import FileStorage

from google.genai import errors as genai_errors

from app.core.db import session as db
from app.features.chat.models import Chat, Job, Message, Analysis
from app.features.chat.services.notification_service import add_notification, send_to_user
from app.features.chat.gemini_service import GeminiService, is_daily_quota, is_rate_limited
from app.features.me.models import User
from app.features.me.services.limits import current_period, refund_use

logger = logging.getLogger(__name__)

_PUSH_TEXT = {
    "analysis_done": {
        "en": ("Analysis complete", "Your contract analysis is ready."),
        "ar": ("اكتمل التحليل", "تحليل عقدك جاهز."),
    },
    "analysis_failed": {
        "en": ("Analysis failed", "We could not finish analyzing your contract."),
        "ar": ("فشل التحليل", "تعذر إكمال تحليل عقدك."),
    },
}


def _push_message(notif_type: str, locale: str | None) -> dict[str, str]:
    texts = _PUSH_TEXT[notif_type]
    title, body = texts.get(locale or "", texts["en"])
    return {"title": title, "body": body}


def _gemini_error_code(exc: Exception) -> str:
    if is_daily_quota(exc):
        return "quota_exhausted"
    return "rate_limited" if is_rate_limited(exc) else "ai_failed"


class JobRunner:
    # In-memory fallback
    _jobs = {}
    _subscribers: dict[str, int] = {}
    _sub_lock = threading.Lock()

    # A queued/running job untouched this long died with its process (restart, Render sleep).
    # The longest run is about 2 Gemini calls x 90 s.
    STALE_AFTER = timedelta(minutes=10)

    # Most recent follow-up messages sent to Gemini as context. Bounded so a long
    # chat cannot blow up the prompt; the current user message is passed separately.
    FOLLOW_UP_HISTORY_LIMIT = 20

    # Terminal (completed/failed) jobs stay in the in-memory index only this long
    # before being dropped, so _jobs cannot grow without bound across restarts.
    _JOBS_TTL = timedelta(hours=24)

    @classmethod
    def add_subscriber(cls, job_id: str) -> None:
        key = str(job_id)
        with cls._sub_lock:
            cls._subscribers[key] = cls._subscribers.get(key, 0) + 1

    @classmethod
    def remove_subscriber(cls, job_id: str) -> None:
        key = str(job_id)
        with cls._sub_lock:
            count = cls._subscribers.get(key, 0) - 1
            if count <= 0:
                cls._subscribers.pop(key, None)
            else:
                cls._subscribers[key] = count

    @classmethod
    def has_subscribers(cls, job_id: str) -> bool:
        with cls._sub_lock:
            return cls._subscribers.get(str(job_id), 0) > 0

    @classmethod
    def create_job(cls, user_id: str, chat_id: str, message_id: str, kind: str, file_paths: str = None) -> Job:
        job = Job(user_id=user_id, chat_id=chat_id, message_id=message_id, kind=kind, file_paths=file_paths)
        db.add(job)
        db.commit()
        cls._purge_terminal_jobs()  # keep the in-memory index bounded
        cls._jobs[str(job.id)] = job
        return job

    @classmethod
    def update_job_status(cls, job_id: str, status: str, error_code: str = None):
        job = db.get(Job, job_id)
        if job:
            if status in ("completed", "failed"):
                # Transition atomically so a job only ends once (no double refund, no completed -> failed).
                updated = db.execute(
                    update(Job)
                    .where(Job.id == job.id, Job.status.in_(("queued", "running")))
                    .values(status=status, error_code=error_code)
                ).rowcount
                if updated != 1:
                    db.rollback()
                    return
                if status == "failed" and job.kind == "analysis":
                    created_at = job.created_at
                    if created_at is not None and created_at.tzinfo is None:
                        created_at = created_at.replace(tzinfo=timezone.utc)
                    refund_use(job.user_id, "scan", current_period(created_at))
            job.status = status
            job.error_code = error_code
            db.commit()
            cls._jobs[job_id] = job
            
            # Notify user on completion or failure of analysis jobs when no SSE stream is attached.
            # The status is already saved: a failed push must not undo it.
            if status in ("completed", "failed") and job.kind == "analysis" and not cls.has_subscribers(str(job.id)):
                try:
                    notif_type = "analysis_done" if status == "completed" else "analysis_failed"
                    user = db.get(User, job.user_id)
                    locale = user.locale if user else None
                    notification_id = add_notification(job.user_id, notif_type, str(job.chat_id))
                    send_to_user(
                        job.user_id,
                        {"type": notif_type, "chat_id": str(job.chat_id), "notification_id": notification_id},
                        notification=_push_message(notif_type, locale),
                    )
                except Exception as e:
                    logger.error("job %s: notification failed: %s", job_id, type(e).__name__)
        elif job_id in cls._jobs:
            # Fallback
            job = cls._jobs[job_id]
            job.status = status
            job.error_code = error_code

    @classmethod
    def fail_if_stale(cls, job) -> bool:
        """Mark a job that can no longer finish as failed (internal). Its temp files are gone with
        the process, so it cannot be re-run. Returns True if it was marked."""
        if job.status not in ("queued", "running") or job.updated_at is None:
            return False
        updated_at = job.updated_at
        if updated_at.tzinfo is None:
            updated_at = updated_at.replace(tzinfo=timezone.utc)
        if datetime.now(timezone.utc) - updated_at <= cls.STALE_AFTER:
            return False
        cls.update_job_status(str(job.id), "failed", "internal")
        return True

    @classmethod
    def _purge_terminal_jobs(cls) -> None:
        """Drop terminal (completed/failed) jobs older than _JOBS_TTL from the in-memory
        index so it cannot grow without bound across restarts."""
        now = datetime.now(timezone.utc)
        for job_id, job in list(cls._jobs.items()):
            if job.status not in ("completed", "failed"):
                continue
            updated_at = getattr(job, "updated_at", None)
            if not isinstance(updated_at, datetime):
                continue
            if updated_at.tzinfo is None:
                updated_at = updated_at.replace(tzinfo=timezone.utc)
            if now - updated_at > cls._JOBS_TTL:
                cls._jobs.pop(job_id, None)

    @classmethod
    def start(cls, job_id: str, gemini_service=None) -> None:
        """Run the job in a background thread so the request answers 202 at once.
        Call it after the job row is committed."""
        app = current_app._get_current_object()

        def _target():
            with app.app_context():  # teardown removes this thread's DB session
                try:
                    cls.run_job(job_id, gemini_service)
                except Exception as e:
                    logger.error("job %s: crashed: %s", job_id, type(e).__name__)

        threading.Thread(target=_target, name=f"job-{job_id}", daemon=True).start()

    @classmethod
    def run_job(cls, job_id: str, gemini_service=None) -> None:
        """Execute a queued job. Any error marks it failed; its temp files are always deleted."""
        job = db.get(Job, job_id)
        if not job:
            return
        # Claim it atomically: if another runner has it, or it already ended, stop.
        claimed = db.execute(
            update(Job).where(Job.id == job.id, Job.status == "queued").values(status="running")
        ).rowcount
        db.commit()
        if claimed != 1:
            return
        file_paths = job.file_paths.split(",") if job.file_paths else []
        try:
            if job.kind == "follow_up":
                cls._run_follow_up(job, gemini_service)
            elif job.kind == "analysis":
                cls._run_analysis(job, gemini_service, file_paths)
        except Exception as e:
            # Log the type only: the message may hold contract text.
            logger.error("job %s: failed: %s", job_id, type(e).__name__)
            db.rollback()
            cls.update_job_status(job_id, "failed", "internal")
        finally:
            cls._cleanup_files(file_paths)

    @classmethod
    def _run_follow_up(cls, job, gemini_service) -> None:
        chat = db.get(Chat, job.chat_id)
        if not chat:
            cls.update_job_status(str(job.id), "failed", "internal")
            return

        user_message = db.get(Message, job.message_id)
        if not user_message:
            cls.update_job_status(str(job.id), "failed", "internal")
            return

        # Latest stored analysis for this chat.
        analysis = db.execute(
            select(Analysis)
            .where(Analysis.chat_id == chat.id)
            .order_by(Analysis.created_at.desc())
        ).scalars().first()
        if not analysis:
            cls.update_job_status(str(job.id), "failed", "validation_failed")
            return

        # Recent chat history for the follow-up prompt, trimmed to a window and
        # without the current user message (it is passed separately as user_message).
        history = db.execute(
            select(Message)
            .where(Message.chat_id == chat.id)
            .order_by(Message.created_at.desc())
            .limit(cls.FOLLOW_UP_HISTORY_LIMIT)
        ).scalars().all()
        chat_history = [
            {"role": m.role, "content": m.text or ""}
            for m in reversed(history)
            if m.id != user_message.id
        ]

        try:
            markdown = gemini_service.follow_up(
                analysis.data, chat_history, user_message.text or ""
            )
        except Exception as e:
            status = e.code if isinstance(e, genai_errors.APIError) else None
            logger.error("job %s: follow_up failed: %s status=%s", job.id, type(e).__name__, status)
            cls.update_job_status(str(job.id), "failed", _gemini_error_code(e))
            return

        assistant = Message(
            chat_id=chat.id,
            role="assistant",
            kind="follow_up",
            text=markdown,
        )
        db.add(assistant)
        db.flush()
        job.result_message_id = assistant.id
        db.commit()

        cls.update_job_status(str(job.id), "completed")

    @classmethod
    def _run_analysis(cls, job, gemini_service, file_paths) -> None:
        chat = db.get(Chat, job.chat_id)
        if not chat:
            cls.update_job_status(str(job.id), "failed", "internal")
            return
        user_message = db.get(Message, job.message_id)
        if not user_message:
            cls.update_job_status(str(job.id), "failed", "internal")
            return

        try:
            data = gemini_service.analyze_contract(file_paths, user_message.text or "")
        except Exception as e:
            status = e.code if isinstance(e, genai_errors.APIError) else None
            logger.error("job %s: analysis failed: %s status=%s", job.id, type(e).__name__, status)
            cls.update_job_status(str(job.id), "failed", _gemini_error_code(e))
            return

        # The assistant's analysis message: GET /v1/chats/{id} lists it with its analysis_id.
        assistant = Message(chat_id=chat.id, role="assistant", kind="analysis")
        db.add(assistant)
        db.flush()
        job.result_message_id = assistant.id
        analysis = Analysis(
            chat_id=chat.id,
            message_id=assistant.id,
            schema_version=str(data.get("schema_version", 1)),
            prompt_version=data.get("prompt_version") or "unknown",  # column is NOT NULL
            data=data,
            risk_level=data.get("risk_level"),
            contract_type=data.get("contract_type"),
        )
        db.add(analysis)
        title = data.get("contract_title")
        if isinstance(title, str) and title.strip():
            chat.title = title.strip()[:300]
        db.commit()
        db.refresh(analysis)
        cls.update_job_status(str(job.id), "completed")

    @classmethod
    def _cleanup_files(cls, file_paths):
        for path in file_paths:
            FilesService.cleanup_file(path)


class FileValidationError(ValueError):
    """status and code follow docs/api-contract.md, Errors."""

    def __init__(self, message: str, status: int = 400, code: str = "validation_failed"):
        super().__init__(message)
        self.status = status
        self.code = code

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

    MAX_FILE_SIZE = 20 * 1024 * 1024  # 20 MB per file
    MAX_TOTAL_SIZE = 20 * 1024 * 1024  # 20 MB total across all files in one request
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
            raise FileValidationError(
                "Unsupported file type. Only JPG, PNG, HEIC, and PDF are allowed.", 415, "invalid_file_type"
            )

        # Check size
        file.stream.seek(0, os.SEEK_END)
        size = file.stream.tell()
        file.stream.seek(0)

        if size > cls.MAX_FILE_SIZE:
            raise FileValidationError(
                f"File size exceeds the {cls.MAX_FILE_SIZE // (1024 * 1024)} MB limit.", 413, "file_too_large"
            )

        # Save to temp folder
        temp_dir = tempfile.gettempdir()
        # Never use the client's filename: it may hold commas (file_paths is comma-joined),
        # path separators, or be long enough to overflow jobs.file_paths.
        filename = uuid.uuid4().hex
        file_path = os.path.join(temp_dir, filename)
        file.save(file_path)

        return file_path

    @classmethod
    def validate_total_size(cls, files) -> None:
        """Reject when the total size of all files in one request exceeds MAX_TOTAL_SIZE."""
        total = 0
        for file in files:
            file.stream.seek(0, os.SEEK_END)
            total += file.stream.tell()
            file.stream.seek(0)
        if total > cls.MAX_TOTAL_SIZE:
            raise FileValidationError(
                f"Total upload exceeds the {cls.MAX_TOTAL_SIZE // (1024 * 1024)} MB limit.",
                413,
                "file_too_large",
            )

    @staticmethod
    def cleanup_file(file_path: str):
        if file_path and os.path.exists(file_path):
            try:
                os.remove(file_path)
            except Exception:
                pass
