# Lanes, protected paths and proposals

Part of [`AGENTS.md`](../../AGENTS.md) (sections 2, 3 and 4). Read it before your first edit in a task.

## 2. Your lane

Your lane is the **Owns** list of your dev's section in [`docs/team-plan.md`](../team-plan.md) (section
0.2). You may create or edit ONLY those paths, the shared items under "Every dev also owns" in the same file
(your feature's migrations, new lines in `backend/requirements.txt` and `backend/.env.example`), and your own
`docs/tasks/<branch>.md` (plan and TODO file). On a `docs/<task>` branch, the docs-lane paths below.
Devs own screens full-stack, so a lane can hold Flutter and backend paths.

Branch names:

| Task | Branch |
|---|---|
| A task in a feature (Flutter or backend side) | `feature/<feature>/<task>`, e.g. `feature/reminders/r1-crud` |
| Backend groundwork (MazenGomaa) | `backend/<task>` |
| Flutter groundwork (hh11909) | `core/<task>` |
| Docs (anyone; contract changes need agreement, section 3) | `docs/<task>`: `docs/**`, `README.md`, `aqdy-spec.md`, `AGENTS.md` and its pointer files |

- **Everything else is out of your lane.** Flutter features never import each other (section 6).
- A PR that touches groundwork (`lib/core`, `lib/shared`, `backend/app/core`, ...) or docs gets the
  `shared-change` label, and its description says which shared files it changes and why.

## 3. Protected shared paths (stop and propose, never edit)

Everything not in your lane (section 2) is protected. In particular, these are protected unless your lane
lists them:

- `lib/core/**` and `lib/shared/**` (includes `lib/core/l10n/`)
- `lib/main.dart`, `lib/app.dart`, `lib/bootstrap.dart`
- Router, dependency injection (DI) and theme files, wherever they live
- `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`
- CI config (`.github/workflows/**` etc.), `build.yaml`
- `tool/**` scripts (you may **run** `tool/gen_l10n.sh`, never edit it)
- Another feature's folder, including its ARB files
- Another feature's backend folder (`backend/app/features/<feature>/`) and its tests
- `backend/app/__init__.py`, `backend/app/core/**`, `backend/tests/conftest.py`, Alembic setup
- **Contracts:** `docs/api-contract.md` and `docs/analysis-schema.md`. Code on both sides depends on them.
  Change them only in a `docs/<task>` PR that the backend and Flutter devs who use them agreed to. Never
  change an endpoint, field or event in code without that.

This includes adding or upgrading packages: dependencies are a shared change. Use only what is already in `pubspec.yaml`.

## 4. When you need a protected change

1. **Stop** work that depends on it.
2. **Tell the dev in chat**: what you need, which file, and why.
3. **Write a proposal** (do not edit the file) in two places: the "Shared-code proposals" section of `docs/tasks/<branch>.md` and the PR description. Include the exact suggested diff in a fenced code block.
4. Continue only with work that does not depend on it. Do **not** work around the restriction by copying shared logic into your feature unless the dev explicitly approves.
