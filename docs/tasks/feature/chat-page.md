# Task: chat page (empty state, streaming analysis card, follow-ups)

- **Branch:** `feature/chat-page` (requested by the dev; convention would be `feature/chat/f1-page`)
- **Feature:** `chat`
- **Dev:** Marwan Mohamed (lane: `lib/features/chat/**`, `test/features/chat/**` — Maro3060's section in `docs/team-plan.md`)
- **Goal:** Build the chat screen (F1 + F2 streaming view + F3 follow-up questions) against the
  design in `docs/ui-design.md` "Chat" and `docs/api-contract.md`, on a fake data source that
  emits schema-shaped SSE events. Attachments are validated by MIME type (JPG, PNG, HEIC, PDF
  only); the composer stays above the keyboard and sends only when there is text or a file.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/chat/`, `test/features/chat/`, and this file):

- `lib/features/chat/domain/**` — entities (`Attachment`, `Analysis`, `ChatMessage`, `ChatEvent`,
  `ChatJob`), `ChatErrorCode`, `ChatFailure`, attachment MIME rules, `ChatRepository`
- `lib/features/chat/data/**` — `ChatDataSource`, `FakeChatDataSource` (schema-shaped SSE),
  `ChatRepositoryImpl` (event parsing + failure mapping)
- `lib/features/chat/presentation/**` — `ChatCubit` + sealed `ChatState`, `ChatPage`, widgets
  (empty state, message bubbles, analysis card, clause card, Markdown viewer, demo attachment
  picker sheet, skeleton blocks)
- `lib/features/chat/l10n/chat_en.arb`, `chat_ar.arb` + generated files (via `tool/gen_l10n.sh chat`)
- `lib/features/chat/chat_injection.dart`, `chat_routes.dart`, `chat_preview.dart`
- `test/features/chat/**`
- `lib/core/l10n/l10n.dart` — only the generated delegate registry change written by
  `tool/gen_l10n.sh chat` (adds `ChatL10n.delegate`); not edited by hand.

Out of scope (explicitly not touching): `lib/app.dart`, `lib/bootstrap.dart`, `lib/core/**`,
`lib/shared/**`, `pubspec.*`, other features, backend, `docs/api-contract.md`,
`docs/analysis-schema.md`, `docs/ui-design.md`.

## UI reference

- Section: `docs/ui-design.md` "Chat" (F1-F4) + "Tokens" + "Differences on every screen".
- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png`.
- Layout I will build:
  1. Empty state: gradient "Hello." heading, one-line subtitle, horizontal suggestion chips
     (tap puts the text in the composer). Only while the chat has no messages.
  2. Messages: meta row above each ("You · 10:42" / "Aqdy · Just now"); user attachments as file
     cards (icon, name, size) above the `primary` bubble, aligned to the end side.
  3. Analysis answer: risk banner (icon + localized level only), two stat tiles (Risk level pill,
     Balance from `party_balance.favors` + reason), Summary + parties rows, "Flagged clauses" +
     count pill + clause cards (severity pill, title, quote in red box, issue, suggestion in blue
     box, category tag, Copy suggestion), key dates rows, `explanation_md` in a Markdown view,
     disclaimer under the card.
  4. Streaming: skeleton blocks in the same shapes until each part arrives (`risk` → `clause`*
     → `key_dates` → `explanation` chunks → `done`/`error`).
  5. Follow-up answers (no files, once a chat exists): plain Markdown bubbles.
  6. Floating composer `AppChatInputBar` in `Scaffold.body` (attach, multiline, round send; mic
     left unset), send enabled only with text or a pending attachment and disabled while a reply
     streams; stays above the keyboard.
  7. Attachments: MIME check (JPG, PNG, HEIC/HEIF, PDF only) with a clear validation message;
     pending files shown as removable chips. A demo picker sheet stands in for the native picker
     until the G5 file-picker package lands.
  8. Bottom navigation: `AppBottomNav` (Chat, History, Remind me, Settings) under the composer.
     Requested by the dev on 2026-12-18 as a deviation from `docs/ui-design.md` rule 2 (drawer
     only); the callbacks are optional and wired by the composition root once the other screens
     exist. `docs/ui-design.md` was not edited (out of lane).
- Skipped (from Skip list and "Differences on every screen"): help (?), "AI PRO"
  badge, scan/export/share header icons that G6 owns; model chips ("Gemini Legal 2.5 Flash",
  "KSA Civil Code 2024"); "OCR parsed - 28 clauses"; fairness score /100; "Critical" level (use
  `high` severity); clause numbers in the severity pill; clause card top-end icon; "Aqdy Legal
  Intelligence" + "Verified" (meta row says "Aqdy"); frames' disclaimer wording (use l10n);
  "Standard practice" line; Arabic reference row; benchmark footnote; "Re-audit"/"Copy counter"
  actions; mic button; marketing copy. Header title/actions/avatar (G6) and Export PDF action
  (F4) are not built here.

## Tests to write first

- [x] Attachment rules: allowed MIME types only (JPG/PNG/HEIC/HEIF/PDF, case-insensitive),
      rejects .docx/.txt/.xlsx/audio/video, enforces max file count and total size
- [x] Repository: send returns the job; SSE events map to typed domain events in order; `error`
      event maps its code; send failure maps to a `ChatFailure` with a code
- [x] Cubit: optimistic streaming analysis accumulates risk → clauses → key dates → explanation
      → done into a complete analysis message; follow-up streams Markdown chunks; new chat with
      text only requires a contract; send failure / job error keep the user message and set an
      error code; attachments validate and can be removed; sending is ignored while streaming
- [x] ChatPage: empty state and suggestion chip fills composer without sending; composer send is
      disabled until text or attachment; picking an unsupported file shows the validation
      message and adds nothing; valid file shows a card and send starts the stream; skeleton
      then analysis card then follow-up bubble render; error card shows localized text; bottom nav
      shows the four tabs and reports taps; Arabic is RTL; composer stays above the keyboard
- [x] `tool/gen_l10n.sh --check chat` passes (EN/AR parity + descriptions)

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Task file, chat ARB files (EN + AR), generate with `tool/gen_l10n.sh chat`
- [x] 2. Domain entities, attachment MIME rules, repository contract + tests
- [x] 3. Fake data source + repository implementation (SSE event parsing) + tests
- [x] 4. `ChatCubit` + sealed state + tests
- [x] 5. Presentation: `ChatPage`, empty state, message list, analysis card, Markdown view,
      demo attachment picker, error card + widget tests
- [x] 6. Wiring inside the feature: `chat_injection.dart`, `chat_routes.dart`,
      `chat_preview.dart` for device verification
- [x] 8. Add `AppBottomNav` to `ChatPage` (Chat, History, Remind me, Settings) on dev request;
      ARB + generated l10n updated (`navChatLabel`) + widget tests
- [ ] 7. Verify on emulator (EN + AR, light/dark, typing → streaming → done) — not run on this
      machine: no emulator attached and `android/app/google-services.json` is missing (the app
      cannot boot); `chat_preview.dart` is ready for the dev to run on a device.
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR
description.

### Proposal: register the chat feature in the app shell

- Files: `lib/app.dart`, `lib/bootstrap.dart` (protected)
- Why: `AppRouter` only renders the chat placeholder unless `shellRoutes` includes the chat
  route, and the cubit/repository must be registered in DI. The feature exposes `chatRoutes`,
  `registerChatDependencies` and `ChatCubit` for this.

```diff
--- a/lib/app.dart
+++ b/lib/app.dart
@@
 import 'package:aqdy/features/auth/auth_routes.dart';
 import 'package:aqdy/features/auth/auth_session.dart';
+import 'package:aqdy/features/chat/chat_routes.dart';
 import 'package:aqdy/shared/widgets/app_shell.dart';
@@
   late final AppRouter _appRouter = AppRouter(
     shellBuilder: (context, state, child) => AppShell(child: child),
+    shellRoutes: chatRoutes,
     standaloneRoutes: authRoutes,
     redirect: widget.authSession.redirect,
```

```diff
--- a/lib/bootstrap.dart
+++ b/lib/bootstrap.dart
@@
 import 'package:aqdy/features/auth/auth_injection.dart';
+import 'package:aqdy/features/chat/chat_injection.dart';
@@
   await configureCoreDependencies();
   registerAuthDependencies(getIt);
+  registerChatDependencies(getIt);
```

### Proposal: add the G5 packages needed for real attachments and Markdown

- File: `pubspec.yaml` (protected; G5, owner hh11909)
- Why: the chat page needs a native file picker restricted to JPG/PNG/HEIC/PDF and a Markdown
  renderer. Today `pubspec.yaml` has neither, so the feature carries a demo picker sheet and a
  small local Markdown view; swap both when G5 lands.

```diff
   go_router: ^18.2.1
+  file_picker: ^8.0.0        # or file_selector; restrict to image/* + application/pdf
+  flutter_markdown_plus: ^1.0.0   # or markdown_widget
```

## Observed issues (not fixed)

- `AppHeader`/`AppShell` cannot yet take a per-route title/actions or avatar (G6), so the chat
  header still shows the brand title and language pill. Contract title and Export PDF action
  (F4) wait for G6.
- `DioExceptionMapper` (`lib/core/network/`) collapses every error response to the same
  `ServerException('The server returned an error.')` and drops the contract `error.code`; the
  repository currently maps `ChatErrorCode` from the HTTP status only.
- `android/app/google-services.json` is missing on this machine, so the app cannot boot with
  `Firebase.initializeApp()`; device verification uses the feature preview entrypoint.
- `AppRouter` falls back to the blank placeholder for `/chat/:id`; reopening a saved chat
  (`GET /v1/chats/{chat_id}` + `GET /v1/analyses/{analysis_id}`) is a later task.

## Progress log

- 2026-12-18: task file created; read `docs/ui-design.md` "Chat", contracts, and the three chat
  frames.
- 2026-12-18: added `chat_en.arb` / `chat_ar.arb` (EN/AR parity + descriptions) and generated
  `ChatL10n` with `tool/gen_l10n.sh chat`; regenerated the delegate registry.
- 2026-12-18: implemented chat domain (`ChatAttachment`, `Analysis*`, `ChatMessage` hierarchy,
  `ChatEvent` hierarchy, `ChatErrorCode`/`ChatFailure`, attachment MIME/size rules), fake
  contract-shaped SSE data source (`FakeChatDataSource`), `ChatRepositoryImpl` + tests.
- 2026-12-18: implemented `ChatCubit` + sealed `ChatState` (`ChatConversationState`): optimistic
  user message, streaming analysis/follow-up updates, attachment validation/removal, error
  handling, send-while-busy guard + tests.
- 2026-12-18: implemented `ChatPage` and presentation widgets: gradient empty state + suggestion
  chips, meta rows, user file cards/bubble, streaming analysis card (risk banner, stat tiles,
  summary, parties, flagged clauses, key dates, Markdown explanation, disclaimer, skeletons),
  follow-up Markdown bubbles, error card, composer with pending chips/validation, demo picker
  sheet, local Markdown renderer. Added widget tests (EN/AR RTL, keyboard inset, errors).
- 2026-12-18: added `chat_injection.dart`, `chat_routes.dart`, `chat_preview.dart` + tests.
  Checks: `flutter analyze` clean, `flutter test test/features/chat` 49 passed,
  `tool/gen_l10n.sh --check chat` OK. Emulator verification not run (see step 7 note).
- 2026-12-18: dev requested `AppBottomNav` on the chat page (deviation from `ui-design.md` rule 2).
  Added optional `onHistory`/`onRemindMe`/`onSettings` callbacks to `ChatPage`, `navChatLabel`
  (EN/AR), bottom nav under the composer, and widget tests (50 chat tests passing). Not pushed.
