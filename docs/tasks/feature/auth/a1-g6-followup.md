# Task: A1 follow-up after G6 (design system)

- **Branch:** `feature/auth/a1-g6-followup`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** The auth screens look as `docs/ui-design.md` says on top of the G6 theme: text links in
  `primary` again, no styling that duplicates the G6 theme, and a proposal for the auth header that G6
  changed in `lib/shared`.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/auth/`, `test/features/auth/`, or this file):

- `lib/features/auth/presentation/pages/login_page.dart` (forgot-password link color)
- `lib/features/auth/presentation/widgets/auth_form_layout.dart` (`SwitchAuthLink` color, `GoogleButton`
  and `AuthCard` lean on the G6 theme)
- `test/features/auth/helpers/pump_page.dart` (pump pages under `AppTheme.light`, as the app does)
- `test/features/auth/presentation/pages/login_page_test.dart`, `sign_up_page_test.dart`

Out of scope (explicitly not touching): `lib/shared/widgets/app_header.dart` (proposal below), fonts and
`pubspec.yaml` (hh11909), gender chips (they keep the radio-mark style from the gender-chips frame;
`AppFilterChip` is a filled filter chip, a different look).

## UI reference

- Section: "Login", "Sign up and complete profile"
- Frames looked at: `docs/ui/login-light.png` (links "Forgot Password?" and "Sign up" are `primary` blue)
- Layout I will build: no layout change. Link colors back to `primary`.
- Skipped: unchanged from A1.

## Tests to write first

- [x] login: "Forgot password?" and "Sign up" links use `colorScheme.primary` (fails on develop: G6's
      `textButtonTheme` makes them `onSurface`)
- [x] sign up: "Log in" link uses `colorScheme.primary`

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Tests run under `AppTheme.light`; link color tests (failing)
- [x] 2. Links use `primary` (forgot password, `SwitchAuthLink`)
- [ ] 3. `GoogleButton` and `AuthCard` drop what the G6 theme now sets
- [ ] 4. Header proposal written here and in the PR description
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

_Written in step 4._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: branch and plan.
