# Technical Documentation: C1 Files Service (AI Agent Guide)

## Overview
This document serves as the technical reference for the `FilesService` implemented under `backend/feature/chat/c1-files`.

## Purpose & Scope
Handles secure receipt, validation (magic bytes / content-based MIME checking), size limitation, and temporary lifecycle management of contract files (images/PDFs) uploaded by users.

## Key Files
- Service implementation: `backend/app/features/chat/services.py`
- Unit tests: `backend/tests/features/chat/files/test_files.py`

## Implementation Details
1. **MIME Validation (`ALLOWED_MAGIC`)**:
   - Explicitly validates binary headers (magic numbers) for:
     - JPEG (`\xff\xd8\xff`)
     - PNG (`\x89PNG\r\n\x1a\n`)
     - PDF (`%PDF`)
     - HEIC/HEIF (`ftypheic`, `ftypheix`, etc.)
   - Rejects all other formats (e.g., .docx, .txt, .xlsx, audio/video) with `FileValidationError`.
2. **Size & Count Limits**:
   - `MAX_FILE_SIZE = 20 * 1024 * 1024` (20 MB).
   - `MAX_FILES_COUNT = 10`.
3. **Temp Lifecycle**:
   - Saved to OS temp directory using UUID-prefixed filenames: `{uuid}_{filename}`.
   - Must be explicitly cleaned up via `FilesService.cleanup_file(path)` after the processing job terminates.
