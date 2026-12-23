# Task: show chat message times in local time

- **Branch:** `feature/chat/fix-message-times`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** Stored messages whose `created_at` is UTC are parsed and displayed in the device's
  local time, both for the user's clock time and for the older-than-a-week date (issue #111).

## Scope declaration

- `lib/features/chat/data/repositories/chat_repository_impl.dart`
- `lib/features/chat/presentation/widgets/chat_meta.dart`
- `test/features/chat/data/chat_repository_impl_test.dart`
- `test/features/chat/presentation/widgets/chat_meta_test.dart`
- `docs/tasks/feature/chat/fix-message-times.md`

Out of scope: other open chat issues (#101 second chat drawer open, #112 failed-analysis reopen),
protected paths, packages, generated l10n. No UI layout or strings change.

## UI reference

None. Time formatting only; layout and widgets are unchanged.

## Tests to write first

- [x] Repository test: a stored UTC `created_at` is parsed as a local `DateTime` at the same
      instant (`isUtc` false).
- [x] Widget/helper tests: `messageClockTime` and the date fallback of `relativeChatTime` format
      a UTC timestamp using its local conversion (fails on a non-UTC machine before the fix).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit.

- [x] 1. Add the failing repository and chat metadata tests.
- [x] 2. Convert message timestamps with `.toLocal()` in the repository parse and chat metadata
      formatting.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None.

## Observed issues (not fixed)

- Other open chat issues assigned to Maro3060: #112 reopening a failed-analysis chat shows the
  skeleton forever. #101 has a separate local branch/PR pending review.

## Progress log

- 2026-12-21: branched from `develop` (`cb97a2b`); wrote the task file and the failing tests
  (`cc86883`). They failed because the repository kept `createdAt` UTC and the metadata helpers
  formatted the UTC clock time / date (`10:30 PM` instead of local `12:30 AM`, `Dec 1` instead of
  local `Dec 2`).
- 2026-12-21: converted parsed `created_at` with `.toLocal()` in `_requiredDate`, and converted the
  timestamp to local time in `relativeChatTime` and `messageClockTime`. `flutter analyze --no-pub`
  is clean and `flutter test test/features/chat --no-pub` passes (129 tests).
