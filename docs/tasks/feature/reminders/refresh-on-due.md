# Task: Refresh the Remind me screen when reminders become due or the app resumes

- **Branch:** `feature/reminders/refresh-on-due`
- **Feature:** `reminders`
- **Dev:** 8asmalaHesham
- **Goal:** The Remind me screen refreshes when the app returns to the foreground and polls while a visible
  upcoming reminder is due, and its card labels (for example "In 5 minutes" / "Due now") update while the
  page stays open instead of waiting for a tab switch.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/reminders/`, `test/features/reminders/`, or
this file):

- `lib/features/reminders/presentation/pages/reminders_page.dart`
- `lib/features/reminders/presentation/cubit/reminders_cubit.dart`
- `test/features/reminders/presentation/pages/reminders_page_test.dart`
- `test/features/reminders/presentation/cubit/reminders_cubit_test.dart`
- `docs/tasks/feature/reminders/refresh-on-due.md`

Out of scope (explicitly not touching): protected/shared files (`lib/app.dart`, `lib/bootstrap.dart`,
`lib/core/**`), other features (`backend/app/features/history/**`, `backend/app/features/chat/**`), the
chat title backfill migration, and generated l10n files.

## UI reference

Only for tasks that build or change a screen or widget (otherwise write "None"). From `docs/ui-design.md`:

- Section: "Remind me" (8asmalaHesham, R3)
- Frames looked at: `docs/ui/reminders-light-with-drawer.png`, `docs/ui/reminders-dark.png`,
  `docs/ui/reminder-modal-dark.png` (read earlier; this task changes no layout)
- Layout I will build: unchanged (same tabs, cards, status pill, linked contract box, date-time row,
  floating create button); only refresh/rebuild behavior changes.
- Skipped (from the Skip list and "Differences on every screen"): unchanged; no new UI elements, strings,
  or colors.

## Tests to write first

- [x] Cubit: `refreshSilently` reloads the current tab without a loading state, and keeps items on failure.
- [x] Page: returning to the foreground (`AppLifecycleState.resumed`) refreshes the current list.
- [x] Page: status labels update as time passes while the page stays open (`In 5 minutes` -> `Due now`).
- [x] Page: an upcoming reminder crossing its due time triggers a refresh so the list can move it out.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Add tests first (cubit silent refresh + page lifecycle/ticker/due refresh).
- [x] 2. Implement `RemindersCubit.refreshSilently` and wire lifecycle observer + one-minute ticker in
      `RemindersPage`.
- [x] 3. Run `flutter analyze` and `flutter test test/features/reminders/`; tick checklist.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR
description.

### Proposal: expose foreground push events from `PushService` (optional, for instant push-driven refresh)

- File: `lib/core/services/notifications/push_service.dart`
- Why: the page now refreshes on foreground resume and every minute while a reminder is due, so it already
  updates without a tab switch. Exposing foreground FCM data lets the screen refresh immediately when a
  `reminder_due` push arrives (instead of waiting up to one minute for the ticker).
```diff
+  final StreamController<PushMessageData> _foregroundController =
+      StreamController<PushMessageData>.broadcast();
+
+  Stream<PushMessageData> get foregroundMessages => _foregroundController.stream;
+
   _subscriptions.add(
     _client.foregroundMessages.listen((message) {
+      _foregroundController.add(message);
       if (_isVisible(message)) {
         unawaited(_show(message));
       }
     }, onError: (Object _, StackTrace _) {}),
   );
```
- Wiring (once exposed): in `lib/features/reminders/reminders_routes.dart` pass
  `getIt<PushService>().foregroundMessages` to `RemindersPage` and in the page refresh when
  `message.data['type'] == 'reminder_due'`.
- Also close `_foregroundController` in `PushService.dispose()`.

## Observed issues (not fixed)

### Reminder card shows "New Chat" while the contract picker shows "Untitled contract"

- Root cause is outside the reminders lane: `GET /v1/reminders` returns `chat_title` from `Chat.title`
  (`backend/app/features/reminders/services/reminders.py`), while `GET /v1/chats` used by the picker returns
  the latest analysis JSON's `contract_title` (`backend/app/features/history/routes.py:168-199`).
- The chat-title fix (`568d4bc`, PR #115) is already on `develop`: `_run_analysis` updates `chat.title` from
  `contract_title` (`backend/app/features/chat/services/__init__.py:247-250`), and migration
  `c8f1e3a4b902_backfill_chat_titles.py` backfills legacy `"New Chat"` / `NULL` rows that have a non-blank
  latest-analysis `contract_title`. Verify the backend is running current `develop` and that
  `alembic upgrade head` has been applied on the deployed database.
- Remaining mismatch: legacy chats whose latest analysis has no `contract_title` keep `"New Chat"` in
  `chats.title`, so reminders show "New Chat" while history/picker returns `null` and the app falls back to
  "Untitled contract". Fix belongs to the history/chat lanes:
  - `backend/app/features/history/routes.py` (`GET /v1/chats`) should return the authoritative `Chat.title`
    (select it and use `row.title`) so it matches `GET /v1/reminders`; add a history route test where
    `Chat.title` and the analysis `contract_title` differ.
  - A follow-up chat migration (or data cleanup) should clear remaining legacy `chats.title = 'New Chat'`
    rows with no analysis `contract_title` to `NULL` so both screens show the untitled fallback.

## Progress log

- 2026-12-21: Investigated root causes, created branch, wrote plan.
- 2026-12-21: Wrote failing tests first, then implemented `refreshSilently` and lifetime/ticker refresh;
  `flutter analyze` clean, `flutter test test/features/reminders/` passed (121 tests), full `flutter test`
  passed (812 tests).
