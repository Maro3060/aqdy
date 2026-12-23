# Backend Plan: Chat Feature Tasks (amr0khaled)

## Overview
This plan outlines the implementation sequence for backend chat tasks assigned to `amr0khaled` under `backend/app/features/chat/`, following standard Aqdy backend patterns.

## Task Breakdown & Branching Structure

1. **C1 Files Service**
   - **Branch:** `backend/feature/chat/c1-files`
   - **Scope:** `backend/app/features/chat/services.py`, `backend/tests/features/chat/test_files.py`
   - **Details:** Temp folder handling, MIME validation by content (JPG, PNG, HEIC, PDF only), size and count limits, cleanup when job ends.

2. **C2 Gemini Service**
   - **Branch:** `backend/feature/chat/c2-gemini`
   - **Scope:** Gemini client integration, prompts (`backend/prompts/analysis_system.md`), response schema validation against `analysis-schema.md` with one retry.

3. **C3 Posts Chats & Messages**
   - **Branch:** `backend/feature/chat/c3-post-chats`
   - **Scope:** `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` endpoints integrating `check_and_count(user_id, "scan")`.

4. **C4 Job Runner & SSE Events**
   - **Branch:** `backend/feature/chat/c4-jobs-sse`
   - **Scope:** Background job runner + `GET /v1/jobs/{job_id}/events` (SSE); triggers `add_notification` and `send_to_user` if disconnected.

5. **C5 Follow-ups**
   - **Branch:** `backend/feature/chat/c5-follow-ups`
   - **Scope:** Chat system prompt (`backend/prompts/chat_system.md`) + stored analysis + recent history, returning Markdown.

6. **C6 Read Endpoints**
   - **Branch:** `backend/feature/chat/c6-read`
   - **Scope:** `GET /v1/chats/{chat_id}` and `GET /v1/analyses/{analysis_id}`.
