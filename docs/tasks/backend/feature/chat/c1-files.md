# Task: C1 files service

- **Branch:** `backend/feature/chat/c1-files`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Implement chat files service (temp folder, MIME check by content for JPG, PNG, HEIC, PDF only, size and count limits, delete when job ends).

## Scope declaration
- `backend/app/features/chat/services.py`
- `backend/tests/features/chat/files/test_files.py`
- `docs/tasks/backend/feature/chat/c1-files.md`

## Tests to write first
- [x] MIME validation (JPG, PNG, HEIC, PDF allowed; others rejected)
- [x] Size and count limits
- [x] Temp folder cleanup

## Steps / TODO
- [x] 1. Write unit tests for FilesService.
- [x] 2. Implement FilesService in `backend/app/features/chat/services.py`.
- [x] 3. Run pytest in backend/.
- [x] 4. Commit and push when task is finished.
