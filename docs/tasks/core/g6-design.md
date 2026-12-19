# Task Plan: G6 Design System (Tokens + Shared Widgets)

## Scope
Build the Aqdy design system in `lib/core/theme/` and `lib/shared/widgets/`: exact light/dark `ColorScheme` from the Figma tokens, risk colors theme extension, text theme with locale-based fonts, shapes; plus the shared widgets needed by more than one feature: inner-screen header (route-provided title/actions, back arrow, avatar), `AppFilterChip`, `AppStatusPill`, section card, and drawer refinements.

## Branch
`core/g6-design` (Flutter groundwork, hh11909 lane)

## Goal
A theme and shared widget library that matches `docs/ui-design.md` "Tokens" and "Shared widgets", usable by settings, subscription, chat, history, notifications and reminders screens, with light/dark themes, LTR/RTL, and no hardcoded colors or text.

## Scope declaration

Files I expect to create/edit (all inside `lib/core/**`, `lib/shared/widgets/**`, `test/core/**`, `test/shared/**`, `pubspec.yaml`, or this task file):

- `lib/core/theme/app_theme.dart` — exact ColorScheme light/dark, text theme, shapes, font families
- `lib/core/theme/app_risk_colors.dart` — NEW risk colors theme extension (safe/caution/danger)
- `lib/shared/widgets/app_filter_chip.dart` — NEW stadium filter chip
- `lib/shared/widgets/app_status_pill.dart` — NEW colored pill with optional dot
- `lib/shared/widgets/section_card.dart` — NEW titled card with icon
- `lib/shared/widgets/app_header.dart` — inner-screen header variant (title, actions, avatar, back arrow, no language pill)
- `lib/shared/widgets/app_drawer.dart` — drawer refinements to match design (deferred — not changed)
- `lib/shared/widgets/app_shell.dart` — support route-provided header title/actions
- `pubspec.yaml` — fonts section (IBM Plex Serif, Tajawal, Fira Sans) — DONE
- `lib/core/fonts/` — NEW font .ttf assets (IBM Plex Serif, Fira Sans, Tajawal non-italic weights)
- `test/core/theme/app_theme_test.dart` — update for exact ColorScheme
- `test/core/theme/app_risk_colors_test.dart` — NEW
- `test/shared/widgets/app_filter_chip_test.dart` — NEW
- `test/shared/widgets/app_status_pill_test.dart` — NEW
- `test/shared/widgets/section_card_test.dart` — NEW

Out of scope: auth header changes beyond removing the language pill from inner header; feature screens (settings, subscription, chat, etc.); `AppBottomNav` removal decision (deferred per ui-design.md).

## UI reference

Only for tasks that build or change a screen or widget:

- Section: `ui-design.md` — "Tokens" (lines 53-97), "Shared widgets" (lines 98-120), "Drawer" (lines 215-244), "Differences on every screen" (lines 36-51)
- Frames looked at: `docs/ui/header.png`, `docs/ui/drawer-dark.png`, `docs/ui/drawer-dark-variant.png`
- Layout I will build:
  1. Theme: light/dark ColorScheme from tokens table, AppRiskColors extension, text theme (IBM Plex Serif headings EN / Tajawal headings AR; Fira Sans body EN / Tajawal body AR), shapes (card radius 16, field radius 12, stadium chips/buttons)
  2. Inner-screen header: menu/back arrow start, serif title set by caller, actions set by caller, avatar end; no language pill
  3. Drawer: match drawer-dark.png layout (history slot, nav items, profile footer slot)
  4. AppFilterChip: stadium filter chip, selected = primary fill
  5. AppStatusPill: small colored pill + optional dot, fed by AppRiskColors
  6. Section card: titled card with icon
- Skipped (from Skip lists): language pill on inner header (auth header only), bottom nav, marketing claims/model names, gradient CTAs beyond AppBrandColors.gradient

## Tests to write first

- [x] app_theme_test: light/dark ColorScheme matches token values exactly
- [x] app_risk_colors_test: safe/caution/danger foreground + container pairs
- [x] app_filter_chip_test: selected/unselected states, stadium shape
- [x] app_status_pill_test: risk-color foreground/container, optional dot
- [x] section_card_test: title, icon, content rendering
- [x] app_header_test: inner header shows title/actions/avatar, no language switch
- [x] app_shell_test: passes title/actions through to header
- [x] app_header_test: auth header shows brand mark, no menu (regression fix)

## Steps / TODO

Each step ends with: flutter analyze + tests, tick here, commit, push.

- [x] 1. Rewrite app_theme.dart with exact light/dark ColorScheme + text theme + shapes + font families
- [x] 2. Create app_risk_colors.dart theme extension
- [x] 3. Create app_filter_chip.dart shared widget
- [x] 4. Create app_status_pill.dart shared widget
- [x] 5. Create section_card.dart shared widget
- [x] 6. Update app_header.dart for inner-screen header (title, actions, avatar, back arrow, no language pill)
- [x] 7. Update app_drawer.dart to match design; update app_shell.dart to pass title/actions (app_drawer deferred — not changed; app_shell updated)
- [x] 8. Add fonts section to pubspec.yaml + bundle font .ttf assets (italic variants removed — unused)
- [x] 9. Run flutter analyze + all core/theme and shared/widgets tests; fix failures
- [x] Final: definition of done (AGENTS.md section 11)
- [x] Fix: auth header brand mark + title fallback + back arrow tooltip (review regression)
- [x] Fix: button minimumSize Size(0,52) instead of Size(double.infinity, 52)

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

- None anticipated beyond pubspec.yaml fonts section (hh11909 owns pubspec.yaml).

## Observed issues (not fixed)

- None remaining.

## Progress log

- 2026-12-19: Created branch `core/g6-design` and task plan; G5 (`core/g5-packages`) merged into develop (PR #39)
- 2026-12-19: Completed all theme widgets, shared widgets, and tests. All 95 tests pass. `flutter analyze` clean. Committed and pushed `core/g6-design`
- 2026-12-19: Fixed auth header brand mark/title/tooltip regression + button infinite-width issue. Committed to `develop`
- 2026-12-19: Bundled font .ttf assets in `lib/core/fonts/` and `pubspec.yaml flutter.fonts`. Removed 16 unused italic variants. Committed to `core/g6-design`
