# Task: Refresh the Remind me screen when reminders become due or the app resumes

- **Branch:** `feature/reminders/refresh-on-due`
- **Feature:** `reminders`
- **Dev:** 8asmalaHesham
- **Goal:** The Remind me screen refreshes when the app returns to the foreground, when a foreground
  `reminder_due` push arrives, and polls while a visible upcoming reminder is due. It also refreshes an
  open Past tab so newly sent reminders appear without switching tabs, and its card labels (for example
  "In 5 minutes" / "Due now") update while the page stays open instead of waiting for a tab switch.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/reminders/`, `test/features/reminders/`, or
this file):

- `lib/features/reminders/presentation/pages/reminders_page.dart`
- `lib/features/reminders/presentation/cubit/reminders_cubit.dart`
- `lib/features/reminders/reminders_routes.dart`
- `test/features/reminders/presentation/pages/reminders_page_test.dart`
- `test/features/reminders/presentation/cubit/reminders_cubit_test.dart`
- `test/features/reminders/presentation/widgets/reminder_card_test.dart`
- `test/features/reminders/reminders_routes_test.dart`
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
- [x] Page: a foreground `reminder_due` push refreshes the current list; other push types do not.
- [x] Page: status labels update as time passes while the page stays open (`In 5 minutes` -> `Due now`).
- [x] Page: countdown steps down minute by minute (`In 3 minutes` -> `In 2 minutes` -> `In 1 minute`)
      before a reminder is due.
- [x] Page: an upcoming reminder crossing its due time triggers a refresh so the list can move it out.
- [x] Page: the open Past tab refreshes on the minute ticker so a newly sent reminder appears as `Sent`
      without switching tabs.
- [x] Page: a foreground `reminder_due` push refreshes the open Past tab too.
- [x] Page/Cubit: network failures keep loaded cards during silent/automatic refreshes (resume and Past
      ticker) and recovery still works.
- [x] Route: `remindersRoutes` wires `PushClient.foregroundMessages` into `RemindersPage`.
- [x] Card/Page: null, empty or whitespace contract titles display "Untitled contract".

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Add tests first (cubit silent refresh + page lifecycle/ticker/due refresh).
- [x] 2. Implement `RemindersCubit.refreshSilently` and wire lifecycle observer + one-minute ticker in
      `RemindersPage`.
- [x] 3. Run `flutter analyze` and `flutter test test/features/reminders/`; tick checklist.
- [x] 4. Refresh an open Past tab on each ticker tick and cover it with a page test; re-run checks.
- [x] 5. Refresh on foreground `reminder_due` pushes via the existing `PushClient` boundary and cover
      it with a page test; re-run checks.
- [x] 6. Complete countdown, automatic-refresh network-failure, route push-wiring and untitled-title
      coverage; re-run checks.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR
description.

### No protected change needed for foreground reminder-due refresh

- The page consumes the existing read-only `PushClient.foregroundMessages` stream, wired in
  `lib/features/reminders/reminders_routes.dart`, alongside `PushService`'s own foreground-display
  listener. No core file was edited.
- Future option: if core later exposes a dedicated `PushService.foregroundMessages` stream, switch the
  route to that stream and remove the direct `PushClient` read.

## Observed issues

### Resolved: reminder card showed "New Chat" while the contract picker showed "Untitled contract"

- Root cause was outside the reminders lane: `GET /v1/reminders` returns `chat_title` from `Chat.title`
  (`backend/app/features/reminders/services/reminders.py`), while `GET /v1/chats` used by the picker returned
  the latest analysis JSON's `contract_title` (`backend/app/features/history/routes.py`).
- The chat-title fix (`568d4bc`, PR #115) is already on `develop`: `_run_analysis` updates `chat.title` from
  `contract_title` (`backend/app/features/chat/services/__init__.py:247-250`), and migration
  `c8f1e3a4b902_backfill_chat_titles.py` backfills legacy `"New Chat"` / `NULL` rows that have a non-blank
  latest-analysis `contract_title`.
- Fixed by `docs/tasks/fix/chat/title-consistency.md`: `GET /v1/chats` now returns the authoritative
  `Chat.title`, so History, Chat and Reminders agree; a follow-up migration clears remaining legacy
  `chats.title = 'New Chat'` rows with no analysis `contract_title` to `NULL`.

## Progress log

- 2026-12-21: Investigated root causes, created branch, wrote plan.
- 2026-12-21: Wrote failing tests first, then implemented `refreshSilently` and lifetime/ticker refresh;
  `flutter analyze` clean, `flutter test test/features/reminders/` passed (121 tests), full `flutter test`
  passed (812 tests).
- 2026-12-21: Added Past-tab auto-refresh on each ticker tick with a page test; synced the branch with
  latest `origin/develop` via merge with no conflicts (left uncommitted as requested). `flutter analyze`
  clean, `flutter test test/features/reminders/` passed (122 tests).
- 2026-12-21: Added foreground `reminder_due` push refresh via the existing `PushClient` stream with a
  page test. `flutter analyze` clean, `flutter test test/features/reminders/` passed (123 tests).
- 2026-12-21: Reviewed refresh behavior and completed coverage: countdown steps, automatic-refresh
  network failures with recovery, Past-tab push refresh, route push-stream wiring, and null/empty
  contract-title fallbacks. `flutter analyze` clean, `flutter test test/features/reminders/` passed
  (129 tests).
