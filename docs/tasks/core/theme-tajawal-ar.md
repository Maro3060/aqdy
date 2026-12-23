# Task: Use bundled Tajawal font for Arabic text (#155)

- **Branch:** `core/theme-tajawal-ar`
- **Feature:** `core` (theme)
- **Dev:** hh11909
- **Goal:** Arabic text uses the bundled Tajawal font instead of falling back to the default font; remove the stale comment claiming font assets are not yet bundled.

## Scope declaration

Files I expect to create/edit:

- `lib/core/theme/app_theme.dart` — make `AppTheme.light`/`AppTheme.dark` locale-aware; use Tajawal for Arabic headings/body; update stale comment.
- `lib/app.dart` — pass `locale` to `AppTheme.light(locale)` / `AppTheme.dark(locale)`.
- `test/core/theme/app_theme_test.dart` — update EN tests to pass locale; add Arabic Tajawal tests.
- `test/widget_test.dart` — update `AppTheme.light`/`AppTheme.dark` references.
- `docs/tasks/core/theme-tajawal-ar.md` — this file.

Out of scope (explicitly not touching):

- `pubspec.yaml` font section (Tajawal already declared + assets present).
- Adding new font files.
- Other text style call sites (only `AppTheme` produces the app text theme).

## UI reference

None — no visual layout changes; only font family changes for Arabic locale.

## Tests to write first

- [ ] Arabic locale uses Tajawal for headings (`displayLarge`, `headlineLarge`, `titleLarge`).
- [ ] Arabic locale uses Tajawal for body (`bodyLarge`, `labelLarge`).
- [ ] English locale still uses IBM Plex Serif for headings and Fira Sans for body.
- [ ] Dark theme Arabic also uses Tajawal.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Write failing Arabic font tests.
- [x] 2. Make `AppTheme.light`/`AppTheme.dark` locale-aware; update comment.
- [x] 3. Pass `locale` from `app.dart`.
- [x] 4. Update `test/widget_test.dart` and all other test helpers.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.

## Progress log

- 2026-12-22: Branched `core/theme-tajawal-ar` from `develop` (`c37f36d`); plan written.