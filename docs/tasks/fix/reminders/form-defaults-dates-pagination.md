# Task: reminder form defaults, invalid key dates and contract pagination

- **Branch:** `feature/reminders/refresh-on-due` (working tree also has the open refresh-on-due task)
- **Feature:** `reminders`
- **Dev:** 8asmalaHesham
- **Goal:** Fix three review issues in the reminders feature:
  1. New reminders default to the next valid future local 09:00 instead of a past 09:00 today.
  2. Invalid key-date entries are skipped while the valid suggestions remain visible.
  3. The contract picker follows `GET /v1/chats` pagination so all contracts load, not only the first 50.
  4. Harden reminders audit edge cases: reject malformed cursor/title types and timezone-less API
     timestamps, validate backend name length after trimming, and preserve seconds/fractions when editing
     a reminder's date or re-picking the same time.

## Scope declaration

Files edited:

- `lib/features/reminders/presentation/cubit/reminder_form_cubit.dart` — next future 09:00 default and
  second/fraction-preserving date/time edits.
- `lib/features/reminders/data/datasources/api_reminders_data_source.dart` — contract pagination,
  invalid-date skipping, strict cursor/title types and UTC timestamp parsing.
- `lib/features/reminders/domain/entities/contract_summary.dart` — corrected title doc comment.
- `backend/app/features/reminders/services/reminders.py` — strict cursor payload types and trimmed name
  length validation.
- `test/features/reminders/presentation/cubit/reminder_form_cubit_test.dart`
- `test/features/reminders/data/api_reminders_data_source_test.dart`
- `backend/tests/features/reminders/test_reminders_routes.py`
- `docs/tasks/feature/reminders/r3-screen.md`
- `docs/tasks/fix/reminders/form-defaults-dates-pagination.md` — this file.

Out of scope: generated l10n files, shared/protected paths, other features, and the pre-existing staged
or unrelated working-tree changes.

## Tests to write first

- [x] Default create time is today 09:00 when it is still in the future, tomorrow 09:00 after 09:00, and
      tomorrow 09:00 exactly at 09:00.
- [x] Invalid/missing/impossible key dates are skipped while valid suggestions from the same response
      are returned; all-invalid dates return an empty list.
- [x] Contract fetching follows `next_cursor` until all pages are loaded and passes each cursor with
      `limit=50`; malformed later pages and repeated cursors fail as invalid responses.
- [x] Audit edge cases: default rollover over month/year, invalid calendar variants and leap day,
      timezone-less timestamps, malformed `next_cursor`/`chat_title`/`title` types, malformed cursor
      payloads, trimmed backend name boundary, and editing reminders with non-minute seconds.

## Steps / TODO

- [x] 1. Add the failing cubit and data-source tests first.
- [x] 2. Implement the next future 09:00 default, skip invalid dates, and page all contracts.
- [x] 3. Update the reminder screen task documentation.
- [x] 4. Run targeted tests, full reminders tests and `flutter analyze` on reminders files.
- [x] 5. Run the full Flutter and backend suites, fixing the audit edge cases and adding coverage.

## Shared-code proposals

_None._

## Observed issues (not fixed)

- The working tree contains unrelated staged changes and the uncommitted refresh-on-due work; these
  changes were kept scoped to the files listed above.

## Progress log

- 2026-12-22: Wrote failing tests first; implemented the three fixes. `flutter analyze
  lib/features/reminders test/features/reminders` clean; `flutter test test/features/reminders/` passed
  (136 tests).
- 2026-12-22: Completed the Reminders audit, added edge-case tests, and fixed malformed cursor/title
  types, timezone-less API timestamps, backend trimmed-name length checks, and second/fraction
  preservation on edit. Reminders tests passed (141 Flutter, 97 backend); full-suite results in the
  handoff report.
