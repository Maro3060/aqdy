# Task: match fake chat validation to the API and close the F6 checklist

- **Branch:** `feature/chat/fake-validation-cleanup`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** `FakeChatDataSource` rejects more than 10 files with the same `400` as
  `ApiChatDataSource` and the backend (instead of `413`), and the chat task files no longer show stale
  checkboxes after F1-F6 merged.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/chat/`, `test/features/chat/`, or a
task file under `docs/tasks/`):

- `lib/features/chat/data/datasources/fake_chat_data_source.dart`
- `test/features/chat/data/fake_chat_data_source_test.dart`
- `docs/tasks/feature/chat/f6-open-chat.md`
- `docs/tasks/feature/chat-page.md`
- `docs/tasks/feature/chat/fake-validation-cleanup.md`

Out of scope (explicitly not touching): `backend/**` (amr0khaled's lane), `lib/app.dart`,
`lib/bootstrap.dart` (wiring proposal is with hh11909), `lib/features/chat/chat_preview.dart`
(still the only way to preview the chat screen without Firebase config), generated l10n, packages.

## UI reference

None. No screen or widget changes; only the fake's error status and task-file checklists.

## Tests to write first

- [x] `FakeChatDataSource` rejects more than `maxAttachmentsPerMessage` files with a `ServerException`
      whose `statusCode` is `400` (matching `ApiChatDataSource` and backend `validation_failed`), not
      `413`.
- [x] Oversized attachments still fail with `413` (existing assertion kept unchanged).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Task file and tests first: change "rejects too many files" to expect `400`; confirm it fails
      against the current fake.
- [x] 2. Fake: split the count check (`400`) from the total-size check (`413`).
- [x] 3. Close the task checklists: tick the F6 Final box with the PR #82 merge note, refresh the stale
      step 7 / Final notes in `chat-page.md`.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

None. The only protected change chat still needs is the shell wiring (route + DI registration, drawer
history, header title), tracked outside this branch; see `docs/tasks/feature/chat-page.md`.

## Observed issues (not fixed)

- The client caps total attachment size at `maxTotalAttachmentBytes` (20 MB), while the backend checks
  `FilesService.MAX_FILE_SIZE` (25 MB per file) only. Both sides stay per contract for now;
  changing either needs agreement (and the backend is out of this lane).
- `lib/features/chat/chat_preview.dart` is an orphaned manual preview entrypoint marked "delete after
  verification"; kept for now because the real app needs `android/app/google-services.json` to boot.

## Progress log

- 2026-12-20: branch created from `develop` (`9f5f1eb`, F6 merged in PR #82).
- 2026-12-20: tests first (`e5537c0`): "rejects too many files" now expects `400` and the
  "At most 10 files." message; confirmed it failed against the old fake (`413`).
- 2026-12-20: split the fake's count check (`400`) from the total-size check (`413`) (`81492a0`);
  `flutter analyze` clean, `flutter test test/features/chat` 122 passed.
- 2026-12-20: ticked the F6 Final box, refreshed the stale `chat-page.md` notes and observed issues.
