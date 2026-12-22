# Task: Switch language offline in settings (#131 item 4)

- **Branch:** `fix/settings/offline-locale`
- **Feature:** `settings`
- **Dev:** hh11909
- **Goal:** Choosing English/Arabic in settings switches the app language immediately, then saves the locale to the server, so the switch also works while the server is unreachable.

## Scope declaration

Files I expect to create/edit:

- `lib/features/settings/presentation/pages/settings_page.dart` — switch `LocaleCubit` before calling `SettingsCubit.updateLocale`.
- `test/features/settings/presentation/pages/settings_page_test.dart` — offline failure and pending-save tests.
- `docs/tasks/fix/settings/offline-locale.md` — this file.

Out of scope (explicitly not touching):

- `SettingsCubit` API/behavior and repository/data source code (failure still sets `actionError`).
- ARB files and generated l10n.
- Header language control (#160).

## UI reference

- Section: "Settings" in `docs/ui-design.md`
- Frames looked at: `docs/ui/settings-light.png`, `docs/ui/settings-dark.png`
- Layout I will build: unchanged — Language section stays English / العربية segmented control.
- Skipped (from the Skip list and "Differences on every screen"): none (no visual changes).

## Tests to write first

- [x] Language switches to Arabic and renders RTL even when `PUT /v1/me` fails, while the localized network error snackbar still appears and is cleared.
- [x] Language switches while the `PUT /v1/me` save is still pending; the save still completes afterwards.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Write failing widget tests for offline locale switch and pending save.
- [x] 2. Switch `LocaleCubit` before `SettingsCubit.updateLocale` in `SettingsPage`.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Issue #160: the auth/header language button only toggles `LocaleCubit` and does not save the locale on the server. Separate issue/owner.
- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.

## Progress log

- 2026-12-22: Branched `fix/settings/offline-locale` from `develop` (`c37f36d`); plan written.
