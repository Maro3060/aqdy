# Task: show failed-analysis state when reopening a chat

- **Branch:** `feature/chat/fix-failed-analysis-reopen`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** Reopening a saved chat whose last analysis failed (or has no stored analysis while no
  job is running) shows the existing error card instead of an analysis skeleton that never ends
  (issue #112). The skeleton stays only for a job that is still running.

## Scope declaration

- `lib/features/chat/domain/entities/chat_conversation.dart`
- `lib/features/chat/data/repositories/chat_repository_impl.dart`
- `lib/features/chat/presentation/cubit/chat_cubit.dart`
- `test/features/chat/data/chat_repository_impl_test.dart`
- `test/features/chat/presentation/cubit/chat_cubit_test.dart`
- `test/features/chat/presentation/pages/chat_page_test.dart`
- `docs/tasks/feature/chat/fix-failed-analysis-reopen.md`

Out of scope: other open chat issues, backend changes, protected paths, packages, generated l10n.
No new strings or widget layout: the existing `ChatErrorCard` with `errorAiFailed` is reused.

## UI reference

None. No screen or widget layout changes; the existing error card and analysis skeleton are reused.

## Tests to write first

- [x] Repository: a stored assistant analysis with `analysis_id: null` and no pending job marks
      `analysisFailed` and is not returned as an incomplete placeholder message.
- [x] Repository: a last user message with files and no assistant analysis (missing result) and no
      pending job marks `analysisFailed`; a pending job or a successful later analysis does not.
- [x] Cubit: opening a conversation with `analysisFailed` sets `errorCode` to
      `ChatErrorCode.aiFailed`; opening a healthy/pending conversation leaves it null.
- [x] Chat page: reopening a failed-analysis conversation shows the localized error card and no
      analysis skeleton.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit.

- [x] 1. Add the failing repository, cubit and page tests.
- [x] 2. Represent the failed/missing analysis on `ChatConversation`, map it in the repository and
      surface it as the existing error card in `openChat`.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None.

## Observed issues (not fixed)

- Other chat issues in the lane: none open after this; #101 and #111 are on their own branches.

## Progress log

- 2026-12-21: branched from `develop` (`2bf90c2`); wrote the task file and the failing tests
  (the new tests reference the missing `ChatConversation.analysisFailed` field).
- 2026-12-21: added `analysisFailed` to `ChatConversation`, filtered unresolved stored analysis
  messages out in the repository, and mapped the flag to `ChatErrorCode.aiFailed` in `openChat`.
  `flutter analyze --no-pub` clean; `flutter test test/features/chat --no-pub` 131 passed.
