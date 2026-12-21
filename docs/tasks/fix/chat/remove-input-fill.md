# Task: remove the filled box inside the chat input

- **Branch:** `fix/chat/remove-input-fill`
- **Feature:** `chat` / shared composer widget
- **Dev:** Maro3060
- **Goal:** The prompt input bar inside the rounded pill currently shows a rectangular filled box behind the text
  because its TextField inherits `filled: true` / `fillColor: surfaceContainerLow` from
  `InputDecorationTheme`. Make the inner field unfilled so only the rounded pill is visible.

## Scope declaration

- `lib/shared/widgets/app_chat_input_bar.dart` (protected path, explicitly approved by the dev for this
  task; needs the `shared-change` PR label)
- `test/shared/widgets/app_chat_input_bar_test.dart` (protected path, explicitly approved)
- `docs/tasks/fix/chat/remove-input-fill.md`

Out of scope: other shared widgets, themes, packages, other chat issues.

## UI reference

`docs/ui-design.md` "Chat", layout item 6, and frame `docs/ui/chat-light-with-drawer.png`: the floating
composer is one rounded pill with a borderless text field; there is no inner filled rectangle. No layout
change, only removing the inherited fill.

## Tests to write first

- [x] `AppChatInputBar` keeps the inner field unfilled under `AppTheme.light` and `AppTheme.dark`
      (the theme sets `InputDecorationTheme.filled: true`).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit.

- [x] 1. Add the failing widget test for the unfilled inner field.
- [x] 2. Set `filled: false` on the `AppChatInputBar` TextField decoration.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None pending. The shared-widget edit was **explicitly approved by Maro3060** in chat after the agent stopped
and explained that `lib/shared/**` and `test/shared/**` are protected under hh11909; the PR needs the
`shared-change` label.

## Observed issues (not fixed)

- Other prompt inputs rendered by `AppTextField` are intentionally filled and stay unchanged.

## Progress log

- 2026-12-21: branched from `develop` (`2bf90c2`); wrote the task file and the failing test
  (fails under both app themes because the inner field inherits `filled: true`).
- 2026-12-21: set `filled: false` on the `AppChatInputBar` TextField; `test/shared/widgets` and
  `test/features/chat` pass, `flutter analyze --no-pub` clean.
