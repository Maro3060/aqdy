# Task: fix chat review findings (2026-12-21)

- **Branch:** `fix/chat/review-findings`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** Fix the review findings in issue #130: keep attachments and typed text after a failed
  send, allow slow uploads, move the contract title and Export PDF action into the inner header,
  render Markdown with `flutter_markdown_plus`, stop duplicated analysis/follow-up content after an
  SSE reconnect, and delete the temporary chat preview entrypoint.

## Scope declaration

Chat lane:

- `lib/features/chat/presentation/cubit/chat_state.dart`
- `lib/features/chat/presentation/cubit/chat_cubit.dart`
- `lib/features/chat/presentation/pages/chat_page.dart`
- `lib/features/chat/presentation/widgets/chat_markdown.dart`
- `lib/features/chat/presentation/widgets/analysis_message_view.dart`
- `lib/features/chat/data/datasources/api_chat_data_source.dart`
- `lib/features/chat/data/repositories/chat_repository_impl.dart`
- `lib/features/chat/domain/entities/chat_event.dart`
- `lib/features/chat/chat_preview.dart` (delete)
- `test/features/chat/**`

Protected paths explicitly approved by the dev for this task (PR needs the `shared-change` label):

- `lib/core/network/sse_reader.dart` (opt-in reconnect callback so chat can reset a replayed
  follow-up answer)
- `lib/shared/widgets/app_shell.dart` and `lib/shared/widgets/app_header.dart` (let the active route
  set the inner header title and actions; optional loading state on a header action)
- `lib/app.dart` (only if the shell wiring needs it)
- `test/core/network/sse_reader_test.dart`, `test/shared/widgets/**`, `test/core/app_wiring_test.dart`
  (tests for the approved shared changes)
- `docs/tasks/fix/chat/review-findings.md`

Out of scope: other features, router constants (item 1 is already done), packages, backend,
generated l10n classes (no new strings are needed).

## UI reference

- Section: `docs/ui-design.md` "Chat" (layout item 1 inner header, item 4 action row / Markdown
  viewer, item 5 follow-up bubbles) and "Shared widgets" (inner-screen header, route-provided title
  and actions).
- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png`, `docs/ui/header.png`.
- Layout I will build:
  - Inner header title: contract title when a chat is open, otherwise the brand header.
  - Inner header action: export-PDF icon action (`AppHeaderAction`, tooltip `exportPdf`) once a
    finished analysis with an `analysis_id` exists; shows progress/disabled while exporting.
  - Remove the Export PDF button from inside the analysis card (ui-design line 205: it moves to the
    header once the route can set header actions).
  - Markdown viewer renders GitHub-flavored Markdown (`*` bullets, italics, `---`, tables) themed to
    the app.
- Skipped (from the Skip list and "Differences on every screen"): model chips, fairness score,
  "Critical" level, clause numbers, clause card top-end icon, "Aqdy Legal Intelligence" sender and
  "Verified" badge, frame disclaimer wording, "Standard practice" line, Arabic reference row,
  benchmark footnote, "Re-audit"/"Copy counter", mic button.

## Tests to write first

- [x] `chat_cubit_test`: a failed send restores `pendingAttachments` and the failed text (and keeps
      the optimistic user message).
- [x] `chat_page_test`: a failed send restores the typed text and file chip in the composer.
- [x] `api_chat_data_source_test`: `sendMessage` sets a longer `sendTimeout` on its request options.
- [x] `chat_markdown_test` / `chat_page_test`: `*` bullets, italics, `---` and tables render as
      Markdown instead of raw text.
- [x] `chat_cubit_test`: a replayed `risk` resets the analysis draft so clauses and explanation are
      not duplicated; a reconnect event resets a follow-up answer before the replay.
- [x] `chat_repository_impl_test`: a reconnect marker becomes `ChatReconnectEvent`.
- [x] `api_chat_data_source_test`: `jobEvents` emits a reconnect event before replayed events.
- [x] `sse_reader_test`: the opt-in `onReconnect` callback fires for each reconnect attempt, not for
      the first connection or a normal `done`.
- [x] `app_shell_test` / `app_header_test`: the route child can set and clear the header title and
      actions; a header action can show a loading state and be disabled.
- [x] `chat_page_test` / `app_wiring_test`: the header shows the contract title and the Export PDF
      action once an analysis finishes, hides it before, and runs the export from the header.
- [x] `chat_routes_test`: opening `/chat/:id` shows the saved contract title in the header.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit.

- [x] 1. Write the failing tests for all findings and the shared header support.
- [x] 2. Failed send keeps files and text (cubit + page).
- [x] 3. Longer upload `sendTimeout` in `ApiChatDataSource.sendMessage`.
- [x] 4. Replace the local Markdown parser with `flutter_markdown_plus`.
- [x] 5. Reset replayed analysis/follow-up content on reconnect (core signal + chat event + cubit).
- [x] 6. Route-provided header title/actions and move Export PDF to the header.
- [x] 7. Delete `lib/features/chat/chat_preview.dart`.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

The shared edits below were **explicitly approved by Maro3060** in chat after the agent stopped and
explained that `lib/core/**`, `lib/shared/**` and `lib/app.dart` are protected under hh11909; the PR
needs the `shared-change` label.

### Approved: `SseReader` reconnect signal
- File: `lib/core/network/sse_reader.dart`
- Why: the chat feature must know when a stream reconnects so it can reset a replayed follow-up
  answer before the server sends every event again.
```dart
Stream<SseEvent> read(
  String path, {
  Map<String, dynamic>? queryParameters,
  void Function()? onReconnect,
})
// In connect(), before the retry request: if (reconnectCount > 0) onReconnect?.call();
```

### Approved: route-provided inner header title and actions
- Files: `lib/shared/widgets/app_shell.dart`, `lib/shared/widgets/app_header.dart` (and
  `lib/app.dart` only if needed)
- Why: `docs/ui-design.md` Chat item 1 and Shared widgets item 1 require the active route to set the
  inner header title (contract title) and actions (Export PDF). Today `AppShell` only receives them
  from the composition root.
```dart
// AppShell becomes stateful, owns an AppHeaderController, exposes it through
// AppHeaderScope; the active route calls update(title: ..., actions: ...) and
// clear(this) on dispose. AppHeaderAction gets an optional loading state.
```

## Observed issues (not fixed)

- `chat_en.arb` / `chat_ar.arb` description of `exportPdf` still says "Button on a finished analysis
  card"; the key and text are unchanged, only its location moves to the header.
- `flutter_markdown_plus` still imports legacy `package:flutter/material.dart`, while the app uses
  `material_ui`; `ChatMarkdown` builds its `MarkdownStyleSheet` explicitly from the app theme instead
  of calling `MarkdownStyleSheet.fromTheme(theme)`.
- Real-device/backend E2E still needs the private `android/app/google-services.json` and
  `backend/.env` / `backend/.venv`; not needed for unit/widget tests.

## Progress log

- 2026-12-21: branched from `develop` (`2980b19`), wrote the task file.
- 2026-12-21: wrote the failing tests for findings 2-6 and the shared header support; confirmed they
  fail for the expected reasons.
- 2026-12-21: implemented failed-send restore (attachments + composer text), 5 minute upload
  `sendTimeout`, `flutter_markdown_plus` renderer, reconnect reset (`SseReader.onReconnect` ->
  `ChatReconnectEvent` -> cubit draft/answer reset), route-provided header title/actions with the
  Export PDF action moved to the header, and deleted `chat_preview.dart`.
- 2026-12-21: `flutter analyze --no-pub` clean; full `flutter test` passes (845 tests). Local commit
  pending push approval.
