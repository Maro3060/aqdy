# Technical Documentation: C3 Chat Endpoints (AI Agent Guide)

## Overview
Reference for `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` integration under `backend/feature/chat/c3-post-chats`.

## Purpose
Entry points for starting new chats (with contract analysis) and sending follow-up messages.

## Key Implementation Details
1. **Endpoint `POST /v1/chats`**:
   - `multipart/form-data`: Accepts `text` (optional) and `files` (required, 1-10 files, PDF/Image).
   - Validates using `FilesService` (C1).
   - Triggers `GeminiService` (C2) analysis job.
   - Returns `202 Accepted` with `chat_id`, `message_id`, `job_id`, `kind: "analysis"`.

2. **Endpoint `POST /v1/chats/{chat_id}/messages`**:
   - `multipart/form-data`: Accepts `text` (optional) and `files` (optional).
   - Triggers `GeminiService` (C2) follow-up job if text present.
   - Returns `202 Accepted` with `message_id`, `job_id`, `kind: "follow_up"`.

3. **Background Jobs**:
   - Both endpoints offload processing to background jobs triggered by `GeminiService`.
   - Temporary file storage managed by `FilesService`.
