# Task: simplify the auth widgets (review follow-up)

- **Branch:** `feature/auth/simplify`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** Less repeated widget code in `lib/features/auth/presentation/`, same screens. No behavior change.

## Scope declaration

- `lib/features/auth/presentation/widgets/email_field.dart` (new): the labeled email field, used by login,
  sign-up and the password reset sheet.
- `lib/features/auth/presentation/pages/login_page.dart`, `sign_up_page.dart`: use `EmailField`.
- `lib/features/auth/presentation/widgets/password_reset_sheet.dart`: use `EmailField` and `AuthErrorText`.
- `lib/features/auth/presentation/widgets/auth_form_layout.dart`: `AuthErrorText` takes the text.
- `lib/features/auth/presentation/widgets/profile_fields.dart`: gender label through `LabeledField`.
- `lib/features/auth/data/datasources/fake_profile_data_source.dart`: doc comment (A2 is merged).
- This file.

Out of scope: cubits (a shared mixin was not shorter), `AuthSession.isSignedIn` (the session tests read it), `AuthCard` stays public (page tests find it by type).

## UI reference

None: no layout change. Only the reset sheet's error line moves from 12 to 16 px below the field, the same
gap as on the pages.

## Tests to write first

Refactor only: `test/features/auth/` (99 tests) must pass before and after; `flutter analyze` clean.

## Steps / TODO

- [x] 1. `EmailField` for login, sign-up and the reset sheet
- [x] 2. `AuthErrorText(text)` shared with the reset sheet
- [x] 3. Gender label through `LabeledField`
- [x] 4. Fake profile source doc comment
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._

## Progress log

- 2026-12-18: plan; steps 1-4 (32046d3, d085f90, 8e151e2, b46525d). 99 auth tests pass, analyze clean.
