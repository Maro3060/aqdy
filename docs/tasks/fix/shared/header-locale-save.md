# Task: Save locale on server when header language switch is used (#160)

- **Branch:** `fix/shared/header-locale-save`
- **Feature:** `shared` (widgets)
- **Dev:** hh11909
- **Goal:** The header language switch saves the chosen locale to the server (`PUT /v1/me`) via `SettingsCubit.updateLocale`, not just toggles `LocaleCubit` locally.

## Scope declaration

Files I expect to create/edit:

- `lib/shared/widgets/app_header.dart` — add `onSetLocale` callback; call it after `LocaleCubit.toggle()`.
- `lib/shared/widgets/app_shell.dart` — add `showLanguageSwitch` and `onSetLocale` parameters; pass through to `AppHeader`.
- `lib/app.dart` — enable `showLanguageSwitch: true` and wire `onSetLocale` to `widget.settingsCubit?.updateLocale(code)`.
- `test/shared/widgets/app_header_test.dart` — add `onSetLocale` tests.
- `test/shared/widgets/app_shell_test.dart` — add shell language switch test.
- `docs/tasks/fix/shared/header-locale-save.md` — this file.

Out of scope (explicitly not touching):

- `SettingsCubit` behavior (unchanged; `updateLocale` already handles PUT + error snackbar).
- `LocaleCubit.toggle()` (unchanged).

## UI reference

None — no visual layout changes; only behavior change when language switch is tapped.

## Tests to write first

- [ ] `app_header_test.dart`: tapping language switch with `onSetLocale` calls it with new code ('ar' from 'en').
- [ ] `app_header_test.dart`: tapping language switch without `onSetLocale` does not crash.
- [ ] `app_shell_test.dart`: shell with `showLanguageSwitch: true` shows language switch; tapping calls `onSetLocale`.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Write failing tests.
- [x] 2. Add `onSetLocale` to `AppHeader`.
- [x] 3. Add `showLanguageSwitch`/`onSetLocale` to `AppShell`.
- [x] 4. Wire `onSetLocale` in `app.dart` to `settingsCubit.updateLocale`.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.

## Progress log

- 2026-12-22: Branched `fix/shared/header-locale-save` from `develop` (`c37f36d`); plan written.