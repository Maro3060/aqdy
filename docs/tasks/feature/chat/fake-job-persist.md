# Task: persist fake job results before the terminal event is yielded

- **Branch:** `feature/chat/fake-job-persist`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** a client that stops reading `FakeChatDataSource.jobEvents` at the `done` event (as
  `ChatCubit._followJob` does with `return`) still finds the stored assistant message, the stored
  analysis and a working PDF export. Today `_finishJob` runs after the `yield`, so cancelling the
  subscription at `done` skips it.

## Scope declaration

- `lib/features/chat/data/datasources/fake_chat_data_source.dart`
- `test/features/chat/data/fake_chat_data_source_test.dart`
- `docs/tasks/feature/chat/fake-job-persist.md`

Out of scope: `ChatCubit` (real backend persists server-side; only the fake has the ordering bug),
generated l10n, packages, protected paths.

## UI reference

None. Data-source ordering bug found while verifying the chat preview on the emulator.

## Tests to write first

- [x] A listener that `break`s out of `jobEvents` on `done` still gets: `pending_job_id == null`,
      the assistant message with `analysis_id` in `fetchChat`, the analysis in `fetchAnalysis`, and
      bytes from `exportAnalysisPdf`.

## Steps / TODO

- [x] 1. Task file and failing test.
- [x] 2. Move `_finishJob` / `_abortJob` before yielding the terminal `done` / `error` event.
- [x] Final: definition of done (AGENTS.md section 11) — local checks pass and PR #88 was merged
      into `develop` (`b409334`).

## Shared-code proposals

None.

## Observed issues (not fixed)

- In the preview, a failed export showed the generic 404 text ("This chat no longer exists") because
  `ApiExceptionMapper` drops the contract error code; out of scope here.

## Progress log

- 2026-12-20: bug found on the emulator: after a finished analysis, Export PDF showed the error card
  ("Couldn't finish" / 404). Root cause: `_followJob` returns on `ChatDoneEvent`, cancelling the
  stream before the fake's `_finishJob` ran after the `yield`.
- 2026-12-20: added the failing test (listener breaks at `done`), moved `_finishJob` / `_abortJob`
  before yielding the terminal event. `flutter analyze` clean; `flutter test test/features/chat`
  123 passed.
- 2026-12-20: verified on the emulator preview (`Medium_Phone_API_37.0`): after the analysis
  finishes, Export PDF opens the system save dialog; SAVE writes a 654 B `%PDF-1.4` file and
  shows the "PDF saved" snackbar. Follow-up and analysis rendering still work.
- 2026-12-20: PR #88 merged into `develop` (`b409334`); ticked Final.
