import uuid
from app.features.chat.services import JobRunner

def test_job_runner_fallback():
    job_id = str(uuid.uuid4())
    JobRunner._jobs[job_id] = type('MockJob', (), {'status': 'queued', 'error_code': None})()
    JobRunner.update_job_status(job_id, 'completed')
    assert JobRunner._jobs[job_id].status == 'completed'
