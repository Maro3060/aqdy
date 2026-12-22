# Task: Fix settings review findings — wrapped "System" label and Arabic plan counter (#141)

- **Branch:** `fix/settings/141-review`
- **Feature:** `settings`
- **Dev:** hh11909
- **Goal:** On a 360 dp phone the Appearance "System" segment stays on one line, and in Arabic the
  plan counters show `used / limit` in the right order (`1 / 10`, `0 / 5`) instead of `10 / 1`,
  `5 / 0`.

## Scope declaration

Files I expect to create/edit:

- `lib/features/settings/presentation/widgets/appearance_section.dart` — let segment labels shrink
  to fit instead of wrapping.
- `lib/features/settings/presentation/widgets/plan_section.dart` — force LTR on the numeric usage
  ratio only (Unlimited stays RTL).
- `test/features/settings/presentation/pages/settings_page_test.dart` — tests for both findings.
- `docs/tasks/fix/settings/141-review.md` — this file.

Out of scope (explicitly not touching):

- `lib/features/settings/l10n/settings_ar.arb` / generated l10n — no ARB change needed.
- Other widgets, other features, backend, packages, contracts.

## UI reference

- Section: "Settings" in `docs/ui-design.md`
- Frames looked at: `docs/ui/settings-light.png`, `docs/ui/settings-dark.png`
- Layout I will build: unchanged — Appearance segmented System / Light / Dark keeps icons and
  labels; plan usage rows keep label at start and ratio at end.
- Skipped: none.

## Tests to write first

- [x] At 360 dp width, the theme labels stay on one line (same height as at 800 dp) with no
      overflow.
- [x] In Arabic, the scans and exports ratios render with `TextDirection.ltr` so "1 / 10" and
      "0 / 5" are not reordered, while Arabic "Unlimited" stays RTL.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Write the failing tests (360 dp Appearance, Arabic plan counter).
- [x] 2. Fix `AppearanceSection` labels and `PlanSection` ratio direction.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present before this task; left untouched and not
  committed.

## Progress log

- 2026-12-22: Branch created from `develop` (`ebb4999`), plan written.
- 2026-12-22: Added failing tests at 360 dp (all three theme labels wrapped to 2 lines) and in
  Arabic (`usageRatio` had no explicit `TextDirection.ltr`). Wrapped segment labels in
  `FittedBox(scaleDown)` with `maxLines: 1`; forced LTR on numeric `usageRatio` only. `flutter
  analyze` clean; `flutter test test/features/settings/` 69 passed.
