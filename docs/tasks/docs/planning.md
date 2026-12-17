# Task: planning docs (architecture, API contract, schema, team plan, AGENTS.md)

- **Branch:** `docs/planning`
- **Feature:** none (docs and shared files; PR gets the `shared-change` label)
- **Dev:** Mazen
- **Goal:** `develop` holds docs that match the planning decisions, so every dev (and their AI agent)
  can start a feature from `develop` without asking how the app and backend fit together.

## Scope declaration

- `docs/architecture.md`, `docs/api-contract.md`, `docs/analysis-schema.md`, `docs/team-plan.md` (new)
- `backend/prompts/analysis_system.md`, `backend/prompts/chat_system.md` (new: system prompts)
- `AGENTS.md`, `README.md`, `aqdy-spec.md` (only where decisions changed it)
- `.github/copilot-instructions.md` (keep the pointer correct for the new lanes)
- `.gitattributes` (new: keep `*.sh` LF)
- this file

Out of scope: any Dart or Python code, `pubspec.yaml`, CI workflows, `android/`, `ios/`.

## Tests to write first

None: docs only. Check instead: every pointer file (`CLAUDE.md`, `GEMINI.md`, `.cursor/rules/project.mdc`,
`.github/copilot-instructions.md`) still points to `AGENTS.md` and says nothing that contradicts it.

## Steps / TODO

Each step ends with: tick here, commit, push.

- [x] 1. Task file
- [x] 2. `.gitattributes` (`*.sh` LF)
- [x] 3. `docs/analysis-schema.md` + system prompts in `backend/prompts/`
- [x] 4. `docs/api-contract.md`
- [x] 5. `docs/architecture.md`
- [x] 6. `docs/team-plan.md` (proposed split, empty name slots)
- [x] 7. `aqdy-spec.md` (risk levels, PDF content, uploads not stored)
- [x] 8. `AGENTS.md` (backend lane, shared-groundwork lane, tooling places) + pointer files
- [x] 9. `README.md` (what it is, setup, where the docs are)
- [x] Final: privacy scan, draft PR to `develop` with the `shared-change` label
- [x] 10. Review fix: reminders stored by Flask with FCM push (contract, architecture, spec)
- [x] 11. `docs/team-plan.md` as a dependency map; platform lead hh11909
- [x] 12. Team split by screen, full-stack ownership: `architecture.md`, `team-plan.md`, `AGENTS.md`, Copilot pointer

## Shared-code proposals

This branch edits shared files on purpose (owner decision: planning docs go to `develop` by one PR that
hh11909 reviews and merges). No code changes.

## Observed issues (not fixed)

- `pubspec.lock` is stale against the current Flutter stable (team item).

## Progress log

- 2026-12-17: branch created from `develop` (f0dad59).
- 2026-12-17: all docs written, one commit each; draft PR #9 to `develop` (`shared-change`).
- 2026-12-17: owner review: reminders server-side; team plan rewritten by dependency (local, not pushed).
- 2026-12-17: team split by screen, full-stack ownership per dev (owner approved; local, not pushed).
