# Task: opening a second chat from the drawer does not load it

- **Branch:** `feature/chat/fix-second-chat-open`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** going from `/chat/a` to `/chat/b` creates a fresh `ChatCubit` for chat b and
  calls `openChat(chatId)`, so the second chat opens from the history drawer
  (issue #101).

## Scope declaration

- `lib/features/chat/chat_routes.dart`
- `test/features/chat/chat_routes_test.dart`
- `docs/tasks/feature/chat/fix-second-chat-open.md`

Out of scope: other open chat issues (#111 local times, #112 failed-analysis reopen), protected
paths, packages, generated l10n.

## UI reference

None. Routing fix; the chat screen itself does not change.

## Tests to write first

- [x] Navigating `/chat/chat-a` → `/chat/chat-b` fetches both chat ids and shows the second
      chat's message (fails today because the `BlocProvider` is reused without a key).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Add the route navigation test (fails for the right reason).
- [x] 2. Key the `/chat/:id` `BlocProvider` with `ValueKey(chatId)`.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None.

## Observed issues (not fixed)

- Other open chat issues assigned to Maro3060: #111 message times in UTC, #112 reopening a
  failed-analysis chat shows the skeleton forever.

## Progress log

- 2026-12-21: branched from `develop` (`cb97a2b`); wrote the task file and the failing route test
  (`76ca360`). The test failed because the second chat never fetched and the first chat's message
  stayed on screen.
- 2026-12-21: added `key: ValueKey(chatId)` to the `/chat/:id` `BlocProvider` in `chat_routes.dart`
  (with the `material_ui` import). The new route test passes; `flutter analyze --no-pub` is clean
  and `flutter test test/features/chat --no-pub` passes (127 tests).
