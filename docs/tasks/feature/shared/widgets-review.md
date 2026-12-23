# Task: Close the open PR #6 review items

- **Branch:** `feature/shared/widgets-review`
- **Feature:** shared widgets (protected paths, approved by the dev for this PR)
- **Dev:** Mazen
- **Goal:** the three items left from the PR #6 review are fixed: no hardcoded brand colors in
  `AppPrimaryButton`, the chat send button always has an accessible label, and screen readers
  announce `AppPrimaryButton` once.

## Scope declaration

- `lib/core/theme/app_brand_colors.dart` (new): `AppBrandColors` theme extension
- `lib/app.dart`: register the extension in `ThemeData.extensions`
- `lib/shared/widgets/app_primary_button.dart`: read colors from the extension; single semantics node
- `lib/shared/widgets/app_chat_input_bar.dart`: send button label from shared l10n when `sendTooltip` is null
- `lib/core/l10n/shared_en.arb`, `shared_ar.arb` (+ regenerated files via `tool/gen_l10n.sh`)
- `test/core/theme/`, `test/shared/widgets/` (matching tests)

Out of scope: dark theme, other widgets' colors.

## Tests to write first

- [x] `AppBrandColors`: `copyWith` and `lerp`
- [x] `AppPrimaryButton` uses the gradient and on-gradient color from the theme extension
- [x] `AppPrimaryButton` exposes one button node labelled once
- [x] Send button has a "Send message" label (EN) when `sendTooltip` is null, and the given one otherwise

## Steps / TODO

- [x] 1. Theme extension + `AppPrimaryButton` colors
- [x] 2. `AppPrimaryButton` single semantics label
- [x] 3. Send button default label (shared l10n)
- [x] 4. Attach and mic default labels (shared l10n, owner request)
- [x] Final: analyze clean, all tests pass, privacy scan, push, draft PR to `develop`

## Observed issues (not fixed)

_None._

## Progress log
- 2026-12-17: theme extension + single button label (0095d1c); send button default label (7344a68).
- 2026-12-17: attach and mic default labels (step 4, added on owner request).
