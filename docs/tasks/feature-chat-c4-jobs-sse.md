# Task Plan: C4 Job Runner & SSE

## Scope
Implement background job runner and SSE job status streaming in `backend/`.

## Plan
1. **Model**: Create `Job` model in `backend/app/features/chat/models.py`.
2. **Database**: Migration for `jobs` table (SQLite/Postgres).
3. **Runner**: Implement job execution manager with in-memory fallback.
4. **Endpoint**: `GET /v1/jobs/{job_id}/events` (SSE).
5. **Integration**: Hook into job completion for `add_notification` and Firebase `send_to_user`.

## Files
- `backend/app/features/chat/models.py`
- `backend/app/features/chat/services/job_service.py`
- `backend/app/features/chat/routes.py`
- `backend/migrations/`
