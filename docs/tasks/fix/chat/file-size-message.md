# Task: correct the file size limit in the upload error

- **Branch:** `fix/chat/file-size-message`
- **Feature:** `chat`
- **Dev:** MazenGomaa (amr0khaled's lane)
- **Goal:** An upload over the per-file limit says "20 MB", the real limit, instead of "25MB".

## Scope declaration

- `backend/app/features/chat/services/__init__.py`: build the message from `MAX_FILE_SIZE`.
- `backend/tests/features/chat/files/test_files.py`: check the number in the message.
- `docs/backend/feature/chat/c1-files/technical_docs.md`: the same wrong number.
- This file.

## UI reference

None.

## Steps / TODO

- [x] 1. Test (fails first), then the message and the doc
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._
