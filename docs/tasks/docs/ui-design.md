# Task: UI design docs

- **Branch:** `docs/ui-design`
- **Feature:** docs
- **Dev:** MazenGomaa
- **Goal:** Every dev knows how their screens look: Figma frames exported into the repo, tokens and shared
  widgets described, each screen's layout, data and "skip" list written, and a UI line per dev in the
  team plan.

## Scope declaration

- `docs/ui/*.png` (exported Figma frames, renamed by screen and theme)
- `docs/ui-design.md` (new)
- `docs/team-plan.md` (UI line per dev, new task G6 for hh11909, A1 wording, mermaid edges)
- `AGENTS.md` (one pointer to `docs/ui-design.md` in section 1)
- this file

Out of scope: code, `api-contract.md`, `analysis-schema.md` (the design adds no contract change: unbacked
design items are skipped).

## Decisions (owner, 2026-12-18)

1. Navigation: drawer only, as in the spec. The bottom nav in some frames is ignored.
2. Design items the spec and contract do not back are not built; the design sets layout and style only.
3. Fonts: Arabic Tajawal; English headings IBM Plex Serif, body Fira Sans.
4. Frames committed to the repo (`docs/ui/`).

## Steps / TODO

- [x] 1. Export the Figma frames (PNG 1x) into `docs/ui/`.
- [x] 2. Write `docs/ui-design.md`: rules, tokens (colors sampled from the frames), fonts, shared widgets,
  per-screen layout, data and skip list.
- [x] 3. `docs/team-plan.md`: UI line per dev, G6 for hh11909, pointers.
- [x] 4. `AGENTS.md` pointer.
- [ ] Final: owner review, push, PR with the `shared-change` label.

## Shared-code proposals

G6 (`docs/team-plan.md`) is the proposal to hh11909: tokens, fonts as assets (`pubspec.yaml`), risk colors
extension, inner-screen header, drawer restyle, `AppFilterChip`, `AppStatusPill`, section card. hh11909
decides the details.

## Observed issues (not fixed)

- `AppTheme` builds both schemes with `ColorScheme.fromSeed`, so the app does not match the design yet
  (G6 fixes it).
- `AppHeader` shows the language pill on every screen; the design keeps it on the auth screens only.

## Progress log

- 2026-12-18: frames exported, ui-design.md and team plan written.
- 2026-12-18: self-review fixes: route-set header title/actions, cross-feature data rules, reopened-chat file cards, paged lists without counts, sampled light greys.
