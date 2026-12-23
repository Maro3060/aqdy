# Task: Reopen a saved chat (`/chat/:id`)

- **Branch:** `feature/chat/f6-open-chat`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** Opening `/chat/:id` (from the history drawer, a reminder, or a notification) loads the chat's
  messages and stored analyses from `GET /v1/chats/{chat_id}` + `GET /v1/analyses/{analysis_id}`, resumes
  a still-running job from `pending_job_id`, and lets the user keep asking follow-ups in that chat.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/chat/**`,
`test/features/chat/**`, or this file):

- `lib/features/chat/domain/entities/chat_conversation.dart` (new)
- `lib/features/chat/domain/entities/chat_message.dart` (`fileCount` on `UserMessage` for reopened messages)
- `lib/features/chat/domain/repositories/chat_repository.dart`
- `lib/features/chat/data/datasources/chat_data_source.dart`
- `lib/features/chat/data/datasources/api_chat_data_source.dart`
- `lib/features/chat/data/datasources/fake_chat_data_source.dart`
- `lib/features/chat/data/repositories/chat_repository_impl.dart`
- `lib/features/chat/presentation/cubit/chat_state.dart`
- `lib/features/chat/presentation/cubit/chat_cubit.dart`
- `lib/features/chat/presentation/pages/chat_page.dart`
- `lib/features/chat/presentation/widgets/user_message_view.dart`
- `lib/features/chat/chat_routes.dart`
- `lib/features/chat/l10n/chat_en.arb`, `lib/features/chat/l10n/chat_ar.arb` + generated files via
  `tool/gen_l10n.sh`
- `test/features/chat/...`

Out of scope (explicitly not touching): `lib/app.dart`, `lib/bootstrap.dart`,
`lib/shared/widgets/app_shell.dart`, `lib/core/**` (chat route registration in the app shell stays a
proposal for hh11909, already recorded in `docs/tasks/feature/chat-page.md`), header title/export
wiring, `FakeChatDataSource`'s `413` status for more than 10 files (reported in F5 observed issues),
`lib/features/chat/chat_preview.dart`.

## UI reference

- Section: `docs/ui-design.md`, "Chat" (Maro3060, F1-F4)
- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png` (same chat screen; F6 adds no new frame)
- Layout I will build: existing chat layout; a reopened user message shows one file card with
  "N files" (ui-design line 183-184: only `file_count` is kept); a skeleton while the saved chat
  loads; the existing error card when opening fails (also when the chat has no messages).
- Skipped (from the Skip list and "Differences on every screen"): same as F1-F4 (model chips,
  fairness score, clause numbers, mic button, ...).

## Tests to write first

- [x] `FakeChatDataSource`: after a job stream ends `fetchChat` returns the user message, the analysis
      or follow-up message and no `pending_job_id`; before the stream ends only the user message and
      `pending_job_id`; `fetchAnalysis` returns the stored analysis JSON; unknown ids throw 404.
- [x] `ApiChatDataSource`: `fetchChat` GETs `/v1/chats/{id}` and `fetchAnalysis` GETs
      `/v1/analyses/{id}` with `Accept-Language`; HTTP and malformed-body errors map to core exceptions.
- [x] `ChatRepositoryImpl.fetchChat`: maps user/analysis/follow-up messages, fetches each analysis into
      its `AnalysisDraft`, derives the pending job kind from the last user message's `file_count`, maps
      HTTP/network errors to chat codes.
- [x] `ChatCubit.openChat`: loads chat id, title and messages; follows `pending_job_id` to `done` and
      sets `analysisId` / `isComplete`; a failure sets `errorCode` and clears loading; `send` is ignored
      while loading.
- [x] `ChatPage`: a reopened user message with `file_count` shows one "N files" card; opening failure
      shows the error card even without messages; loading shows the skeleton.
- [x] `chatRoutes` declares both `AppRoutes.chat` and `AppRoutes.chatWithId` (walks id parameter).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Task file, branch from latest `develop`.
- [x] 2. Tests first for data source, repository, fake, cubit, page and routes.
- [x] 3. Domain + data: `ChatConversation`, `fetchChat`/`fetchAnalysis`, mapping in repository.
- [x] 4. Presentation: `openChat` cubit + pending job resume + closed-send guard; state fields.
- [x] 5. UI: `N files` reopened card, loading skeleton, error card with empty messages; EN/AR strings
      through `tool/gen_l10n.sh`.
- [x] 6. Route `/chat/:id` in `chat_routes.dart`.
- [x] Final: definition of done (AGENTS.md section 11) — merged in PR #82 (`9f5f1eb`).

## Shared-code proposals

Chat route registration is still pending with hh11909 (`lib/app.dart` / `lib/bootstrap.dart`); see
`docs/tasks/feature/chat-page.md`. Nothing new needed for F6: `AppRoutes.chatWithId` /
`AppRoutes.chatFor` already exist, and `AppRouter` already handles a `/chat/:id` deep link.

_None yet._

## Observed issues (not fixed)

- `FakeChatDataSource` returned `413` for more than 10 files while the backend and `ApiChatDataSource`
  return `400 validation_failed` (from F5); fixed in `feature/chat/fake-validation-cleanup`.
- `lib/features/reminders/reminders_routes.dart` already navigates to `AppRoutes.chatFor(chatId)` and
  `HistoryDrawerSection` takes `onOpenChat`; until hh11909 registers `chatRoutes` in the shell and
  passes `history:` / `onOpenChat` in `app.dart`, `/chat/:id` still lands on the placeholder in the
  running app.

## Progress log

- 2026-12-20: task file created; branch `feature/chat/f6-open-chat` fast-forwarded from `develop`
  (`a91aade`, includes S1, H1, H2, R1-R3).
- 2026-12-20: implemented F6 end to end: `ChatConversation`, `fetchChat`/`fetchAnalysis` in the
  datasource/repository/fake (fake now mirrors the backend: assistant message and analysis stored only
  on `done`, cleared on `error`), `openChat` cubit with pending-job resume, reopened "N files" card,
  loading skeleton and error card with empty messages/EN+AR plural strings, and `/chat/:id` route.
  `flutter analyze` clean; `flutter test test/features/chat` passes (122 tests).
- 2026-12-20: merged into `develop` via PR #82 (`9f5f1eb`).
