# Technical Doc: C4 Job Runner & SSE

## Overview
C4 implements asynchronous job tracking for analysis/follow-up tasks. It provides:
1. **Persistent Job Tracking**: Uses a database model (`Job`) with in-memory fallback for resilience.
2. **Real-time Status Updates**: SSE endpoint for clients to stream job lifecycle events.
3. **Background Notification**: Automatic push notification when a job completes while the user is disconnected.

## Components
- **`Job` Model**: Tracks `status`, `error_code`, and timestamps in `jobs` table.
- **`JobRunner` Service**: Orchestrates status updates. It tries to commit to the DB, failing over to a local dictionary cache if the DB is inaccessible.
- **`GET /v1/jobs/<job_id>/events`**: SSE stream that polls the DB/cache and yields JSON-serialized status updates.
- **Notification Hook**: Calls `notify_job_complete` when a job moves to `completed` or `failed`.

## Workflow
1. **Creation**: `create_job()` inserts a new `Job` record.
2. **Execution**: Worker tasks update job status via `update_job_status()`.
3. **Subscription**: Client opens an SSE connection to `/v1/jobs/<job_id>/events`.
4. **Completion**: Worker updates status -> `update_job_status` triggers `notify_job_complete`.
5. **Cleanup**: Client finishes SSE stream once status is `completed` or `failed`.
