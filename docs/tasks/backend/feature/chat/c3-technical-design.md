# Technical Design: C3 Chat Endpoints Integration

## Overview
Integration of `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` with `FilesService` and `GeminiService`.

## Logic
1. **POST /v1/chats**:
    - Validates presence of files.
    - Uses `FilesService` to validate and store attachments.
    - Creates `Chat`, `Message` (user role), and `Job` (kind: "analysis") records in DB.
    - Commits transaction.

2. **POST /v1/chats/{chat_id}/messages**:
    - Validates chat existence and ownership.
    - Checks for `text` or `files`.
    - Determines `kind` ("analysis" if files, "follow_up" if text only).
    - Uses `FilesService` if files present.
    - Creates `Message` and `Job` records.
    - Commits transaction.

## Integration
- **FilesService**: Validates Mime types/size via magic numbers.
- **GeminiService**: Handles `analysis_contract` and `follow_up` calls to Gemini.
- **Background Jobs**: Endpoints return 202; logic for queue/thread execution pending.

## Testing
- Mocks used for `FilesService` and `GeminiService` (via `pytest` patching).
- Full coverage for success and validation failure cases.
