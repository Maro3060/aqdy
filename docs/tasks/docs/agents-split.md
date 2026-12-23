# Task: split AGENTS.md so agents load less every session

- **Branch:** `docs/agents-split` (stacked on `docs/ui-design`, PR #19, which also changes `AGENTS.md`)
- **Feature:** docs
- **Dev:** MazenGomaa
- **Goal:** `AGENTS.md` keeps only the rules every session needs; the details move to `docs/agents/*.md`,
  which agents read when a trigger applies. No rule changes meaning.

## Scope declaration

- `AGENTS.md`
- `docs/agents/lanes.md`, `workflow.md`, `flutter.md`, `backend.md` (new)
- Pointer files: `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/project.mdc`, `.github/copilot-instructions.md`
- This file

Out of scope: any other doc. Section numbers stay the same, so existing references such as
"`AGENTS.md` section 5" still work.

## UI reference

None.

## Tests to write first

- [x] Check: every non-empty line of the old `AGENTS.md` appears in `AGENTS.md` + `docs/agents/*.md`
  (differences only in relative link paths and the backend heading).

## Steps / TODO

- [x] 1. Move sections 2-8, 9.1 and 11 into `docs/agents/`, verbatim; leave a summary and a link in `AGENTS.md`.
- [x] 2. Add the "read when" table at the top of `AGENTS.md`; no `@` imports, so tools do not load the files up front.
- [x] 3. Pointer files say to read the `docs/agents/` files `AGENTS.md` names.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Fixed in passing: section 5 step 5 said "definition of done (section 10)"; the checklist is section 11.

## Progress log

- 2026-12-18: `AGENTS.md` 18.2 KB -> 9.2 KB loaded each session.
