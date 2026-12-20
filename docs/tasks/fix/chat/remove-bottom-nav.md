# Task: remove the bottom navigation bar

- **Branch:** `fix/chat/remove-bottom-nav`
- **Feature:** `chat` (plus shared widget cleanup)
- **Dev:** MazenGomaa
- **Goal:** The chat screen has no bottom bar; the side drawer is the only navigation (ui-design rule 2).

## Scope declaration

- `lib/features/chat/presentation/pages/chat_page.dart`: drop the bar and its unused nav callbacks; the
  composer now keeps the bottom system inset (SafeArea bottom).
- `lib/features/chat/l10n/chat_{en,ar}.arb` (+ regenerated chat l10n): drop `navChatLabel`.
- `lib/shared/widgets/app_bottom_nav.dart` and its test: deleted. `shared_widgets_preview.dart`: bar removed.
- `test/features/chat/...`: nav tests replaced by "no bottom bar" and "composer pads above the system nav".
- `docs/ui-design.md`: `AppBottomNav` marked deleted.

Shared change, approved by the owner (develop fix, edit shared code directly).

## UI reference

- Section: Chat, rule 2 "Drawer only" in `docs/ui-design.md`.
- Layout: messages, composer. No bottom nav.

## Steps / TODO

- [x] 1. Remove the bar, widget, string and tests; analyze + full `flutter test`
- [x] Final: definition of done

## Shared-code proposals

_None._ (Shared edits made directly, see scope.)

## Observed issues (not fixed)

- Running `tool/gen_l10n.sh` on develop changes the committed auth generated files: they are stale versus
  `auth_*.arb`. Left untouched.
