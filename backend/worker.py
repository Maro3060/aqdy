"""Render background worker: polls queued Job rows and executes them via JobRunner.run_job."""

import os
import time
import logging
from sqlalchemy import select as sa_select

from app import create_app
from app.core.config import Settings
from app.core.db import session as db_session
from app.features.chat.models import Job
from app.features.chat.services import JobRunner
from app.features.chat.gemini_service import GeminiService

logger = logging.getLogger(__name__)

POLL_INTERVAL = int(os.environ.get("WORKER_POLL_INTERVAL", "2"))


def run_worker() -> None:
    """Poll loop: pick up queued jobs, run them, mark completed/failed."""
    settings = Settings.from_env()
    app = create_app(settings)
    gemini_service = GeminiService()

    with app.app_context():
        while True:
            try:
                job = db_session.execute(
                    sa_select(Job).where(Job.status == "queued").order_by(Job.created_at.asc()).limit(1)
                ).scalars().first()
            except Exception:
                logger.exception("worker: failed to query jobs; retrying")
                time.sleep(POLL_INTERVAL)
                continue

            if job is None:
                time.sleep(POLL_INTERVAL)
                continue

            job_id = str(job.id)
            logger.info("worker: running job %s kind=%s", job_id, job.kind)
            try:
                JobRunner.run_job(job_id, gemini_service)
            except Exception:
                logger.exception("worker: job %s failed", job_id)
                try:
                    JobRunner.update_job_status(job_id, "failed", "worker_error")
                except Exception:
                    logger.exception("worker: failed to mark job %s as failed", job_id)

            time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    run_worker()
