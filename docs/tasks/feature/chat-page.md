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
- [x] 7. Verify on emulator (`Medium_Phone_API_37.0`, `chat_preview.dart` + fake source, temporary
      placeholder `google-services.json`, removed afterwards): EN + AR (RTL) empty state, attach
      menu + device picker, PDF attachment chip, send → analysis card, Export PDF via the system
      save dialog (654 B `%PDF-1.4` file, "PDF saved"), follow-up question → Markdown answer, and
      light + dark themes. Streaming intermediate frames are covered by cubit/widget tests.
      Real-backend E2E still waits on `android/app/google-services.json`, a reachable `BASE_URL`
      and the shell wiring below.
- [x] Final: definition of done (AGENTS.md section 11) — F1-F6 are merged in `develop` (F6 via #82,
      cleanup via #84, fake-job fix via #88) and the emulator preview flow is verified. Real-app E2E
      is blocked on the protected shell wiring (issue #85) and the missing Firebase/backend config,
      all outside this lane.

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

### Proposal: put the drawer menu button on the start side

- Status: **applied locally on 2026-12-18 after explicit dev approval** (local commit only, not
  pushed). PR needs the `shared-change` label.
- Files: `lib/shared/widgets/app_header.dart`, `lib/shared/widgets/app_shell.dart`,
  `test/shared/widgets/app_shell_test.dart` (protected, shared widgets / hh11909)
- Why: `AppShell` passes the hamburger `AppHeaderAction` in `AppHeader.actions`, which renders
  on the **end** side (after the language pill). The `Scaffold.drawer` opens from the **start**
  side (left in English, right in Arabic), so the button and drawer are on opposite sides in
  both languages, and the button jumps sides when the language changes. `docs/ui-design.md`
  ("Shared widgets", item 1) puts the menu icon on the start side, next to the title.
- Change: `AppHeader` gets an optional `leading` slot rendered before the brand mark;
  `AppShell` passes the menu button there instead of at the front of `actions`.

```diff
--- a/lib/shared/widgets/app_header.dart
+++ b/lib/shared/widgets/app_header.dart
@@
 /// Top bar of the app, used as `Scaffold.appBar` in place of [AppBar].
 ///
-/// Layout: brand mark and title on the start side, then the language switch
-/// and the feature's [actions] on the end side. With no [title] it shows the
-/// brand "Aqdy AI". The language switch reads and toggles the app-wide
+/// Layout: optional [leading] button, brand mark and title on the start side,
+/// then the language switch and the feature's [actions] on the end side. With
+/// no [title] it shows the brand "Aqdy AI". The language switch reads and
+/// toggles the app-wide
 /// [LocaleCubit], so it needs one above it (App provides it).
 class AppHeader extends StatelessWidget implements PreferredSizeWidget {
   const AppHeader({
     super.key,
     this.title,
+    this.leading,
     this.actions = const [],
     this.brandIcon = Icons.auto_awesome,
   });
 
   /// Replaces the "Aqdy AI" brand title when set.
   final String? title;
 
+  /// Optional button on the start side before the brand mark, e.g. the
+  /// drawer opener in [AppShell].
+  final Widget? leading;
+
   /// Feature buttons shown after the language switch, e.g. [AppHeaderAction].
   final List<Widget> actions;
@@
             child: Row(
               children: [
+                if (leading != null) ...[
+                  leading!,
+                  const SizedBox(width: 8),
+                ],
                 Container(
                   width: 40,
                   height: 40,
```

```diff
--- a/lib/shared/widgets/app_shell.dart
+++ b/lib/shared/widgets/app_shell.dart
@@
-  /// Extra header buttons after the drawer opener and the language switch.
+  /// Extra header buttons after the language switch.
   final List<Widget> actions;
@@
     return Scaffold(
       appBar: AppHeader(
-        actions: [
-          Builder(
-            builder: (context) => AppHeaderAction(
-              icon: Icons.menu,
-              tooltip: l10n.openMenuTooltip,
-              onPressed: () => Scaffold.of(context).openDrawer(),
-            ),
+        leading: Builder(
+          builder: (context) => AppHeaderAction(
+            icon: Icons.menu,
+            tooltip: l10n.openMenuTooltip,
+            onPressed: () => Scaffold.of(context).openDrawer(),
           ),
-          ...actions,
-        ],
+        ),
+        actions: actions,
       ),
```

```diff
--- a/test/shared/widgets/app_shell_test.dart
+++ b/test/shared/widgets/app_shell_test.dart
@@
   testWidgets('drawer follows Arabic and RTL', (tester) async {
@@
     expect(find.text('الإعدادات'), findsOneWidget);
   });
+
+  testWidgets('menu button and drawer are on the same side in EN and AR', (
+    tester,
+  ) async {
+    final localeCubit = LocaleCubit(MemoryPreferencesStore());
+    addTearDown(localeCubit.close);
+
+    await tester.pumpWidget(shell(localeCubit: localeCubit));
+    expect(tester.getCenter(find.byIcon(Icons.menu)).dx, lessThan(400));
+    await openDrawer(tester);
+    expect(tester.getRect(find.byType(Drawer)).left, 0);
+    await tester.tapAt(const Offset(790, 590));
+    await tester.pumpAndSettle();
+
+    await localeCubit.toggle();
+    await tester.pumpAndSettle();
+    expect(tester.getCenter(find.byIcon(Icons.menu)).dx, greaterThan(400));
+    await openDrawer(tester);
+    expect(tester.getRect(find.byType(Drawer)).right, 800);
+  });
 }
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

### Proposal: add `file_picker` for the real device file picker

- Status: **applied locally on 2026-12-19 after explicit dev approval** (local commits only,
  not pushed). PR needs the `shared-change` label. `pubspec.lock` updated by `flutter pub get`
  and left uncommitted per AGENTS.md; the dev commits it with the shared change.
- File: `pubspec.yaml` (protected; hh11909). `pubspec.lock` will also update; per AGENTS.md it
  is not committed, the dev checks/commits it with the shared change.
- Why: the dev asked for the attach button to open the phone's file manager and pick real files
  instead of the demo list in `demo_attachment_sheet.dart`. Flutter has no built-in file
  picker and `pubspec.yaml` has none, so the picker package is a shared dependency change.
  `file_picker` uses the Android Storage Access Framework (`ACTION_OPEN_DOCUMENT`), so it opens
  the system file browser / "all files" view with multi-select. Only JPG/JPEG, PNG, HEIC/HEIF
  and PDF can be attached (product invariant); other picked types still go through the
  existing client MIME validation and show the localized rejection message.
- Feature-side follow-up (chat lane, no other shared files): replace
  `showDemoAttachmentSheet` in `ChatPage._pickAttachment` with a `FilePicker` call, map
  `PlatformFile` name/size/extension to `ChatAttachment` (MIME from the extension), keep the
  existing `ChatCubit.attach` validation, remove the demo sheet and its demo-only strings
  (`attachSheet*`) from the chat ARBs, add tests around the picker adapter.

```diff
   go_router: ^18.2.1
+  file_picker: ^13.6.3
```

### Proposal: add `image_picker` for the attach source menu's camera option

- Status: **applied locally on 2026-12-19 after explicit dev approval** (local commits only,
  not pushed). PR needs the `shared-change` label. `pubspec.lock` updated by `flutter pub get`
  and left uncommitted per AGENTS.md; the dev commits it with the shared change.
- File: `pubspec.yaml` (protected; hh11909). `pubspec.lock` updates by `flutter pub get` and is
  left uncommitted per AGENTS.md.
- Why: the dev asked for an attach menu with **Camera**, **Device files** and **Google Drive**.
  `file_picker` (already approved) has no camera capture, so camera photos need
  `image_picker` (`ImageSource.camera`). Android requires no manifest edits or storage
  permission for this. Device files keep the existing `file_picker` system browser; Google
  Drive opens the same Android system document picker, where the Google Drive provider is
  available under "Show roots" (Drive is installed on the test emulator). Native menu strings
  go into the chat ARBs (EN/AR) with descriptions.
- Feature-side follow-up (chat lane): `AttachmentSource` enum (`camera`, `device`, `drive`),
  bottom-sheet menu on the attach button with the three sources, camera capture in
  `FilePickerAttachmentPicker`, picker source tests and widget tests, ARB + l10n regeneration.

```diff
   go_router: ^18.2.1
   file_picker: ^13.6.3
+  image_picker: ^1.2.4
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
- Google Drive in the attach menu opens the Android system document picker; it only shows a
  Google Drive root when the Drive app is installed and signed in with a registered
  DocumentsProvider. The test emulator has Drive installed but not registered, so only local
  roots appear there.
- `AppRouter` falls back to the blank placeholder for `/chat/:id` until `chatRoutes` is passed in
  `app.dart` (see the shell proposal above). F6 added the `/chat/:id` route itself.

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
- 2026-12-18: dev reported the drawer opening on the wrong side after a language change.
  Verified: the drawer opens from the start side (left EN / right AR), but the hamburger is in
  `AppHeader.actions` (end side), so button and drawer are always opposite and the button
  jumps sides on language toggle. Dev chose to match the menu button to the drawer side.
  Wrote the shared-code proposal above (`AppHeader.leading` + `AppShell`). Dev explicitly
  approved applying it locally; applied the diff, added the shared widget test. Verified:
  `flutter analyze` clean, `flutter test` 318 passed. On the emulator preview: EN has the menu
  at the left and the drawer opens from the left; AR has the menu at the right and the drawer
  opens from the right. Local commit only, not pushed.
- 2026-12-19: fixed bottom nav vs Android system navigation bar. `ChatPage` wrapped the whole
  column in `SafeArea`, which lifted the bar off the screen edge instead of letting it own the
  bottom inset; changed it to `SafeArea(bottom: false)` so `AppBottomNav`
  (`BottomNavigationBar` viewPadding) extends its surface to the edge and pads its labels above
  the system nav bar, matching `shared_widgets_preview`. Added a widget test for the system
  inset geometry (14 chat page tests pass). Not pushed.
- 2026-12-19: replaced the demo attachment sheet with the real device file picker after dev
  approval for the `file_picker` dependency. Added the `AttachmentPicker` contract, the
  `FilePickerAttachmentPicker` (Android SAF / system document browser, multi-select, JPG/JPEG,
  PNG, HEIC/HEIF, PDF), `sourceUri` on `ChatAttachment`, extension-to-MIME mapping in
  `attachment_rules.dart`, DI registration, and injectable fake picker in tests. Removed the
  demo sheet and its demo-only ARB keys; regenerated chat l10n. Checks: `flutter analyze`
  clean, `flutter test test/features/chat` 58 passed. Not pushed.
- 2026-12-19: dev asked for an attach menu with Camera / Device / Google Drive; `image_picker`
  approved locally (proposal above). Added `AttachmentSource` (`camera`, `device`, `drive`) to
  `AttachmentPicker`, camera capture in `FilePickerAttachmentPicker` (Drive uses the same
  Android system document picker as Device), the `attachment_source_sheet.dart` bottom sheet
  wired from the attach button, and chat ARB keys `attachMenuTitle`, `attachFromCamera`,
  `attachFromDevice`, `attachFromDrive`, `attachMenuCancel` (EN/AR + regenerated l10n). Tests:
  picker source mapping (camera/drive/cancel) and widget tests for the menu (EN + AR, cancel,
  source passed to picker). Checks: `flutter analyze` clean, `flutter test test/features/chat`
  64 passed, full `flutter test` 332 passed. `pubspec.lock` updated but uncommitted. On the
  emulator preview: attach opens the menu (Add a file: Take a photo / Choose from device /
  Google Drive / Cancel); Device opens the Android system document picker; Take a photo opens
  the camera and a captured photo returns as a pending attachment chip with send enabled;
  Google Drive opens the same Android system document picker. On the test emulator the picker's
  "Open from" roots show only local storage (no Google Drive root) because the Drive app is not
  signed in / has no DocumentsProvider registered there; it appears on a device with Drive set
  up. Not pushed.
- 2026-12-20: refreshed step 7/Final notes and the `/chat/:id` observed issue after F6 merged
  (PR #82); fake count error aligned with the API in `feature/chat/fake-validation-cleanup`.
- 2026-12-20: verified the chat preview on `Medium_Phone_API_37.0` using a temporary git-ignored
  placeholder `android/app/google-services.json` (removed afterwards; the real config is still
  needed for the app). EN and AR/RTL: empty state, attach menu + system picker, PDF chip, send →
  analysis card, Export PDF → system save dialog → 654 B `%PDF-1.4` file + "PDF saved", follow-up
  → Markdown answer. Light and dark themes both rendered (screenshot mean brightness ~236 light
  vs ~31 dark). Found and fixed a fake-only bug: `ChatCubit` stops reading `jobEvents` at `done`,
  so the fake's `_finishJob` after `yield` never ran and Export PDF returned 404; fixed with a
  regression test on local branch `feature/chat/fake-job-persist` (`1e6f8e8`, not pushed; 123 chat
  tests pass there). The AR preview run used a temporary locale fallback edit, reverted before
  commit. Real-backend E2E still waits on the shell wiring (#85), `google-services.json` and
  `backend/.env`.
- 2026-12-20: PRs #84 and #88 merged into `develop`; PR #89 (history/notifications integration) and
  #87 (S2 subscription) also merged. Tick the lane's Final: the chat lane's definition of done is
  complete, while real-app `/chat/:id` E2E remains tracked by issue #85 (hh11909's protected shell
  wiring) plus the real config files.
