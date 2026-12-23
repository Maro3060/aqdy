# Task: login fits without scrolling, gender choices fixed

- **Branch:** `fix/auth/login-no-scroll`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** On a 360-wide phone (Galaxy A23) the login screen shows everything, including "Sign up",
  with no scroll. The brand tagline is gone. Gender is one row of two choices the same height and
  shape as the age field.

## Scope declaration

- `lib/features/auth/presentation/widgets/auth_form_layout.dart`: brand block is the logo tile only
  (56 px; no app name, the header has it; no tagline); tighter gaps; smaller "or" divider and
  sign-up link padding.
- `lib/features/auth/presentation/pages/login_page.dart`: compact "Forgot password?" link, smaller gap
  before "Log in".
- `lib/features/auth/presentation/widgets/profile_fields.dart`: age 9 : gender 11; gender is a row of
  two 60 px choices with a radio mark, field-shaped (radius 16), with button/selected semantics.
- `lib/features/auth/l10n/auth_{en,ar}.arb` (+ regenerated auth l10n): `brandTagline` removed.
- `test/features/auth/presentation/pages/{login,sign_up}_page_test.dart`.
- `docs/ui-design.md`: Login item 2.

## UI reference

- Sections: Login, Sign up in `docs/ui-design.md`; frame `signup-dark-gender-chips.png`.
- Owner asked (2026-12-21): no scroll on login, remove "عقدي للذكاء القانوني", gender looked odd
  (chips wrapped onto two lines under each other).

## Steps / TODO

- [x] 1. Tests: login fits 360x700 (EN, AR), no tagline; gender row as tall as age, semantics
- [x] 2. Layout and gender changes; `flutter analyze`, `flutter test test/features/auth/`
- [x] Final: definition of done

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._
