# Task: G2 light and dark themes

- **Branch:** `core/g2-themes`
- **Feature:** `core`
- **Dev:** hh11909
- **Goal:** Provide light and dark `ThemeData` built from `AppBrandColors`, and make the app follow the system brightness.

## Scope declaration

Files expected to change (all in the `hh11909` lane):

- `lib/core/theme/app_theme.dart` (new)
- `lib/app.dart`
- `test/core/theme/app_theme_test.dart` (new)
- `test/widget_test.dart`
- `docs/tasks/core/g2-themes.md`

Out of scope: theme persistence and `ThemeCubit` (settings S1), settings UI, feature screens, typography
and component redesigns, the temporary shared-widgets preview, dependencies, backend paths.

## Tests to write first

- [ ] Light and dark themes use their matching brightness in `ThemeData` and `ColorScheme`.
- [ ] Both themes register `AppBrandColors.brand`.
- [ ] Both color schemes are derived from the brand seed color.
- [ ] The app uses the light theme under light platform brightness.
- [ ] The app uses the dark theme under dark platform brightness.

## Steps / TODO

Each step ends with focused checks, ticking this file, commit, and push.

- [ ] 1. Add `AppTheme` with light/dark themes built from `AppBrandColors`.
- [ ] 2. Configure `MaterialApp.router` with light, dark, and system theme mode.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Onboarding: `android/app/google-services.json` is missing; ask Mazen for the shared file. Debug
  fingerprints were extracted for the dev to send to Mazen.
- `gh` is unavailable, so no draft PR was opened.
- On Windows, `tool/gen_l10n.sh` picks the Microsoft Store `python3` stub; worked around with a temporary
  `python3` shim outside the repo. The script was not changed.
- Untracked `devtools_options.yaml` existed before this task; left untouched.

## Progress log

- 2026-12-18: branch created from `develop` at `7c3e8dd`; onboarding checks and existing tests passed.
