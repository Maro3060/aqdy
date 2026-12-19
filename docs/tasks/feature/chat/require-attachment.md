# Task: block text-only messages in a new chat

- **Branch:** `feature/chat/require-attachment`
- **Feature:** `chat`
- **Dev:** Marwan Mohamed (lane: `lib/features/chat/**`, `test/features/chat/**` — Maro3060's section in `docs/team-plan.md`)
- **Goal:** A new chat must start with an attached contract file. While the chat has not started
  (`chatId == null`) and no file is attached, the composer's send button stays disabled and typing
  text shows the localized contract-required hint instead of allowing a send attempt. Attaching a
  file clears the hint and enables sending; follow-up messages in an existing chat stay text-only.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/chat/`, `test/features/chat/`, and this file):

- `lib/features/chat/presentation/widgets/chat_composer.dart` — disable send until a file is
  attached on a new chat, show `contractRequired` while text is typed with no attachment
- `test/features/chat/presentation/pages/chat_page_test.dart` — widget tests for the disabled
  send / hint and for attaching a file enabling the send
- `docs/tasks/feature/chat/require-attachment.md` — this file

Out of scope (explicitly not touching): `lib/shared/**`, `lib/core/**`, `lib/app.dart`, ARB files
(existing `contractRequired` string is reused), cubit/repository/data layer (the cubit guard is
already covered by its tests), other features, `pubspec.*`.

## UI reference

From `docs/ui-design.md`, section "Chat (Maro3060, F1-F4)":

- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png`
- Layout I will build: the existing composer stays unchanged; when the chat is new and no file is
  attached, the round send button is disabled (existing disabled style) and the shared composer
  issue line above the input bar shows the localized `contractRequired` text once the user has
  typed something. The line disappears when a file is attached.
- Skipped (from the Skip list and "Differences on every screen"): no new visual elements beyond the
  existing disabled send style and composer issue line.

## Tests to write first

- [x] Widget: typing text in a new chat without an attachment shows the contract-required hint,
      keeps the send button disabled, sends nothing and keeps the typed text.
- [x] Widget: attaching a file clears the hint and lets the typed text be sent with the attachment.
- [x] Cubit guard for text-only new chats stays green.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push (push only after dev verification).

- [x] 1. Update the composer and widget tests for the disabled send / hint behavior.
- [x] 2. Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None for this task._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: task file created from `origin/develop` (`b5dd029`). Wrote failing widget tests
  first (`text-only new chat cannot send and shows the hint`, `attaching a file clears the hint and
  sends the typed text`), then updated `ChatComposer` to disable send on a new chat without a file
  and show `contractRequired` while text is typed. Verified: `flutter analyze` clean; `flutter test
  test/features/chat/` 65 passed. Rebuilt the emulator preview and visually confirmed the hint and
  disabled send button. Commits stay local until the dev verifies and asks to push.
