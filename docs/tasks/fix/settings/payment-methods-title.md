# Task: Rename the settings "Billing" section title to "Payment Methods"

- **Branch:** `fix/settings/payment-methods-title`
- **Feature:** `settings`
- **Dev:** hh11909
- **Goal:** The settings section card titled "Billing" / "الفوترة" reads "Payment Methods" in
  English and "طرق الدفع" in Arabic.

## Scope declaration

Files I expect to create/edit:

- `lib/features/settings/l10n/settings_en.arb` — `billingTitle` value and description.
- `lib/features/settings/l10n/settings_ar.arb` — `billingTitle` value and description.
- `lib/features/settings/l10n/generated/**` — regenerated with `tool/gen_l10n.sh settings`.
- `lib/features/settings/presentation/widgets/billing_section.dart` — doc comment only.
- `test/features/settings/presentation/pages/settings_page_test.dart` — EN and AR title tests.
- `docs/tasks/fix/settings/payment-methods-title.md` — this file.

Out of scope (explicitly not touching):

- ARB key name `billingTitle`, `BillingSection` class name, other widgets, other features,
  `docs/ui-design.md`, historical task docs, backend, packages.

## UI reference

None (text-only change; layout unchanged).

## Tests to write first

- [x] English settings page shows "Payment Methods" instead of "Billing".
- [x] Switching the settings page to Arabic shows "طرق الدفع" instead of "الفوترة".

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Update the failing tests for the EN and AR section title.
- [x] 2. Update both ARB files and regenerate l10n.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present before this task; left untouched and not
  committed.

## Progress log

- 2026-12-22: Branch created from `develop` (`ebb4999`), plan written.
- 2026-12-22: Added failing EN and AR title tests. Updated `billingTitle` in both ARBs and
  regenerated settings l10n with `tool/gen_l10n.sh --no-check settings` (validated the ARBs
  separately with Python because Git Bash picked the Windows Store `python3` stub). `flutter
  analyze` clean; `flutter test test/features/settings/` 66 passed.
