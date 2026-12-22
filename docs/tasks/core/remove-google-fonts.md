# Task: Remove the unused google_fonts dependency (#156)

- **Branch:** `core/remove-google-fonts`
- **Feature:** `core` (packages)
- **Dev:** hh11909
- **Goal:** Remove the unused `google_fonts` package from `pubspec.yaml` and regenerate
  `pubspec.lock` so it adds no build time, APK size or possible network font fetch. Fonts stay
  bundled from `lib/core/fonts/`.

## Scope declaration

Files I expect to edit:

- `pubspec.yaml` — remove `google_fonts`.
- `pubspec.lock` — regenerated with `flutter pub get`.
- `docs/tasks/core/remove-google-fonts.md` — this file.

Out of scope: `lib/**`, tests, theme/font changes (#155), other packages, Android/iOS folders.

## UI reference

None (no screen or widget change).

## Tests to write first

Dependency-only removal, no runtime code change. No new tests; verify with the lockfile,
`flutter analyze` and the existing test suite.

- [x] `pubspec.yaml` and `pubspec.lock` no longer list `google_fonts`.
- [x] `flutter analyze` is clean and the existing tests pass.

## Steps / TODO

Each step ends with checks, tick here, commit, push.

- [x] 1. Remove `google_fonts` from `pubspec.yaml` and regenerate `pubspec.lock` with
      `flutter pub get`.
- [x] 2. Run `flutter analyze` and the test suite.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present before this task; left untouched.

## Progress log

- 2026-12-22: Branch created from `develop` (`6aaa4ac`), plan written.
- 2026-12-22: Removed `google_fonts` from `pubspec.yaml` and regenerated `pubspec.lock` (only the `google_fonts` entry removed). `flutter analyze --no-pub` clean; `flutter test --no-pub` 883 passed.

