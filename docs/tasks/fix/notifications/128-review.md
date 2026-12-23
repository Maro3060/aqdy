# Task: Fix notifications and history review findings (#128)

- **Branch:** `fix/notifications/128-review`
- **Feature:** `notifications` (+ `history` search / drawer callback)
- **Dev:** nesmaelsayed393
- **Goal:** Close every finding in issue #128: make the notifications feed reload per visit, survive
  busy/marking and failed states, keep filter chips reachable, localize all text and relative times,
  page/filter the feed, match the Notifications design, fix history search to look only at clause
  `quote`/`issue`, delete dead FCM tokens, and navigate away when the open chat is deleted.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/notifications/`,
`lib/features/history/`, their backend features, their tests, or this file):

- `lib/features/notifications/**`, `test/features/notifications/**` — items 1-7, 9 (Flutter side)
- `backend/app/features/history/routes.py`, `backend/tests/features/history/test_history_routes.py` — item 8
- `backend/app/features/notifications/services/fcm.py`,
  `backend/tests/features/notifications/test_fcm_service.py` — item 9
- `lib/features/history/history_drawer.dart`,
  `lib/features/history/presentation/widgets/history_drawer.dart`,
  `test/features/history/**` — item 10 callback side
- `docs/tasks/fix/notifications/128-review.md` — this file

Shared-change items applied for `hh11909` review (owner: `hh11909`):

- `lib/app.dart` — item 7 notifications header title; item 10 `onChatDeleted` callback.

Out of scope: other features, backend core, migrations, packages, contracts, generated l10n (regenerated
only with `tool/gen_l10n.sh`).

## UI reference

From `docs/ui-design.md`, section "Notifications":

- Frames looked at: `docs/ui/notifications-light.png`, `docs/ui/notifications-dark.png`
- Layout I will build:
  1. Shell inner header (menu, "Notifications", avatar) — title comes from the composition root.
  2. "Mark all read" text button at the end above the chips.
  3. Filter chips: All / Analyses / Reminders (localized, client-side by `type`, no counts, paged).
  4. Day group labels ("Today", "Earlier", localized).
  5. Card per item: start border by type (`analysis_done` primary, `analysis_failed` error,
     `reminder_due` tertiary), type icon, localized title line from `type`, unread dot, localized
     relative `created_at`, one localized body line with contract/reminder `title`.
  6. Tap: mark read, open the chat (`chat_id`).
  7. Loading, error (localized), empty (chips stay visible), populated, loading-more and retry states.
- Skipped (from the Skip list and "Differences on every screen"): in-page push banner card, fourth
  "Sys..." filter chip, invented notification types/titles, tag pills, per-card action buttons,
  "Live Push Dispatch" card, bottom nav, "Notifications & Alerts" heading and dot.

## Tests to write first

- [x] `notifications_injection_test.dart`: notifications cubit is a factory; two instances differ;
      real API source used with `BASE_URL`.
- [x] `notifications_routes_test.dart`: leaving and returning to `/notifications` creates a fresh cubit
      and reloads the feed; tapping still opens the chat; filter survives mark read.
- [x] `notifications_cubit_test.dart`: `loadMore` appends without full-page loading; load-more failure
      keeps items and sets retry flag; failed `markRead` emits `NotificationsError` with unchanged page
      and does not throw; `markAllRead` works while a filter hides unread items.
- [x] `notifications_page_test.dart`: marking read / marking all read keeps the list on screen; a
      filtered empty result keeps the chips visible; selected chip stays selected after mark-read saved;
      pagination loads the next page; all page strings localized in EN/AR; no page `AppBar`.
- [x] `notification_item_test.dart`: relative time uses shared l10n (EN and AR); start border uses
      `BorderDirectional`.
- [x] Backend `test_fcm_service.py`: `UnregisteredError` tokens are deleted, other failures keep the
      token, another user's token is untouched, no token/content logged.
- [x] Backend `test_history_routes.py`: search does not match `flagged_clauses` JSON keys or
      `severity`; still matches `quote`/`issue`.
- [x] History drawer tests: successful delete calls `onChatDeleted(chatId)`; failed delete does not.
- [x] App wiring test: deleting the open chat navigates to the new chat route; deleting another chat
      keeps the current chat route.

## Steps / TODO

- [x] 1. Write failing notifications Flutter tests (injection/routes/cubit/page/item).
- [x] 2. Implement notifications fixes (factory, states, paging, l10n, design, tests pass).
- [x] 3. Write failing backend tests and implement history search + FCM token cleanup.
- [x] 4. Write failing history callback/app wiring tests and implement history callback + shared
      `app.dart` changes.
- [x] 5. Final: definition of done (AGENTS.md section 11): analyze, Flutter tests, backend pytest.
      Note: real-DB backend tests (`db` fixture) are skipped locally because `TEST_DATABASE_URL` is not
      set; non-DB backend tests pass. CI / a machine with the test database should run the full suite.

## Shared-code proposals

Applied on this branch for `hh11909` to review and merge (shared-change PR).

### Proposal: notifications title in the shell header

- File: `lib/app.dart`
- Why: the notifications page drops its own duplicate `AppBar`; the shell header should show
  "Notifications" like Settings/Subscription.

```diff
+import 'package:aqdy/features/notifications/l10n/generated/notifications_l10n_extension.dart';
@@ shellBuilder
       return AppShell(
         title: state.matchedLocation == AppRoutes.settings
             ? context.settingsL10n.settingsTitle
+            : state.matchedLocation == AppRoutes.notifications
+            ? context.notificationsL10n.navNotificationsLabel
             : onSubscription
             ? context.subscriptionL10n.subscriptionTitle
             : null,
```

### Proposal: leave the open chat when the history drawer deletes it

- File: `lib/app.dart`
- Why: deleting the chat that is currently open left it on screen. The history drawer exposes
  `onChatDeleted(chatId)`; the composition root decides whether the current route is that chat.

```diff
         history: HistoryDrawer(
           onOpenChat: (chatId) => context.go(AppRoutes.chatFor(chatId)),
+          onChatDeleted: (chatId) {
+            if (state.matchedLocation == AppRoutes.chatFor(chatId)) {
+              context.go(AppRoutes.chat);
+            }
+          },
         ),
```

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-21: Created branch `fix/notifications/128-review` from `develop` (`2980b19`) and drafted this
  plan from issue #128.
- 2026-12-21: Fixed notifications items 1-7: cubit factory per route visit; feed states keep the page
  and filter while marking/reading/saving; failed mark-read/mark-all keep the unchanged page and show a
  localized snackbar; chips stay above the empty state; cursor paging auto-loads from the footer with a
  localized retry; EN/AR strings added and generated; relative times use shared strings; cards grouped
  Today/Earlier with directional start border; page `AppBar` removed and shell header title wired in
  `lib/app.dart`.
- 2026-12-21: Fixed backend item 8 (history `q` searches only `contract_title`, `summary`,
  `explanation_md`, and each flagged clause's `quote`/`issue`) and item 9 (`send_to_user` deletes
  `UnregisteredError` tokens and logs counts only).
- 2026-12-21: Fixed item 10: `HistoryDrawer`/`HistoryDrawerSection` expose optional `onChatDeleted`,
  called only after a successful delete; `lib/app.dart` navigates to `AppRoutes.chat` when the deleted
  chat is open. Added history and notifications app wiring tests.
