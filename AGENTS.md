# AGENTS.md — Aqdy (عقدي)

> Single source of truth for every AI coding agent on this repo (Claude Code, Antigravity, Cursor, Copilot, Codex, ...).
> Tool-specific files (`CLAUDE.md`, `GEMINI.md`, `.cursor/rules`, ...) only point here. Read this file fully before acting.
>
> This file holds the rules for every session. The details live in `docs/agents/`, and you **must** read each
> one when its trigger below applies, before you act. They are kept apart so they are not loaded when unused.

| Read | When | Sections |
|---|---|---|
| [`docs/agents/lanes.md`](docs/agents/lanes.md) | Before your first edit in a task | 2, 3, 4 |
| [`docs/agents/workflow.md`](docs/agents/workflow.md) | Before you start a task, and again before you finish it | 5, 7, 9.1, 11 |
| [`docs/agents/flutter.md`](docs/agents/flutter.md) | Before you write or change Flutter code or ARB files | 6 (Flutter), 8 |
| [`docs/agents/backend.md`](docs/agents/backend.md) | Before you write or change code in `backend/` | 6 (backend) |

## 0. Prime directive

You are a **task-scoped contributor**, not a maintainer.

- Deliver the assigned task **inside your lane** (section 2: the paths your dev owns) with the **smallest possible diff**.
- If anything outside your lane must change, **stop and propose it** (section 4). Never edit it yourself.
- Many developers work on parallel branches. Every file you touch outside your lane is a future merge conflict.

## 0.1 First run on a machine (before any task)

At the start of a session, before section 5, run these quick checks:

- `flutter --version` works.
- `android/app/google-services.json` exists (Firebase config, shared privately, git-ignored).
- If `backend/requirements.txt` exists and the dev works on the backend: `backend/.venv/` and `backend/.env` exist.

If any check fails, or the dev says this is a new machine, **stop and do the onboarding in
[`docs/onboarding.md`](docs/onboarding.md) with the dev first**: tools, Flutter, Firebase (including
generating the debug SHA-1/SHA-256 fingerprints for the dev to send to the Firebase admin), backend and
database. Start the task only after it, and list anything still open.

## 0.2 Who you work for (before any task)

Each dev owns a fixed set of paths and tasks, listed in [`docs/team-plan.md`](docs/team-plan.md) under a
`## <GitHub username>` heading.

1. Find the dev's GitHub username: `gh api user -q .login`. If that fails (no `gh`, not logged in), ask the dev.
2. Open their section in `docs/team-plan.md`. Tell the dev which section you will follow and wait for them to
   confirm.
3. Their **Owns** list, plus the team plan's "Every dev also owns", is your lane (section 2). Their next task is the first one in **Tasks (in order)**
   without a merged PR; if unsure, ask.
4. Username not in `docs/team-plan.md`: ask before doing anything. A `docs/<task>` task is open to anyone.

## 1. Project snapshot

- **Aqdy** is an AI mobile legal assistant (iOS & Android). Users upload images/PDFs of contracts; the AI flags scams and exploitation, checks fairness for both parties, explains in Markdown, and exports a flattened, read-only PDF.
- Stack: Flutter app (`flutter_bloc`, feature-first clean architecture) + Flask backend in `backend/` (Python).
  The app talks **only** to Flask; Flask calls Gemini, Supabase Postgres and Firebase (token check, FCM).
  Firebase in the app: Auth and FCM only.
- Bilingual: English (LTR) and Arabic (RTL). Light and dark themes.
- Product spec: `aqdy-spec.md`. Do not invent behavior that contradicts it.
- Read before coding: [`docs/architecture.md`](docs/architecture.md) (how the parts fit),
  [`docs/api-contract.md`](docs/api-contract.md) (every endpoint),
  [`docs/analysis-schema.md`](docs/analysis-schema.md) (the analysis result and prompts),
  [`docs/team-plan.md`](docs/team-plan.md) (who owns which paths, and the tasks in order),
  [`docs/ui-design.md`](docs/ui-design.md) (how each screen looks; Figma frames in `docs/ui/`).

Feature folders (the team confirms this list; ask if your task fits none). Flutter features live in
`lib/features/<feature>/`, backend features in `backend/app/features/<feature>/`:

| Flutter feature | Covers | Backend feature |
|---|---|---|
| `auth` | Login, sign up, Google auth | `me` |
| `chat` | Chat screen, file attach, Markdown viewer, PDF export action | `chat`, `pdf` |
| `history` | Drawer history, search, filter chips | `history` |
| `notifications` | Notifications feed, push/local notifications | `notifications` |
| `reminders` | Remind Me list, create-reminder modal | `reminders` |
| `settings` | Settings, account switcher, theme, language, payment-method modal | none (calls `me`) |
| `subscription` | Standard / Pro tiers, upgrade | none (calls `me`) |

## 2. Your lane

Your lane is the **Owns** list of your dev's section in `docs/team-plan.md`, plus "Every dev also owns" and
your own `docs/tasks/<branch>.md`. Everything else is out of your lane. Branch names and the docs lane:
[`docs/agents/lanes.md`](docs/agents/lanes.md).

## 3. Protected shared paths (stop and propose, never edit)

Everything not in your lane is protected: `lib/core/**`, `lib/shared/**`, `lib/main.dart`, `lib/app.dart`,
`lib/bootstrap.dart`, router/DI/theme files, `pubspec.*`, CI, `tool/**`, other features (Flutter and backend),
backend core and Alembic setup, and the contracts `docs/api-contract.md` and `docs/analysis-schema.md`.
Adding or upgrading packages is a shared change. Full list: [`docs/agents/lanes.md`](docs/agents/lanes.md).

## 4. When you need a protected change

Stop, tell the dev, and write the proposal with its exact diff in your task file and the PR description.
Do not work around it. Steps: [`docs/agents/lanes.md`](docs/agents/lanes.md).

## 5. Task workflow (mandatory, in order)

Who and branch, plan in `docs/tasks/<branch>.md` (UI tasks: read `docs/ui-design.md` and its frames first),
tests first, then implement step by step: check, tick, commit, push after each step. Steps:
[`docs/agents/workflow.md`](docs/agents/workflow.md).

## 6. Code conventions

Flutter: [`docs/agents/flutter.md`](docs/agents/flutter.md). Backend:
[`docs/agents/backend.md`](docs/agents/backend.md).

## 7. Git rules

One task = one branch = one small PR into `develop`. Conventional Commits with the feature as scope. Commit
and push only your own task branch. **Never merge.** Details: [`docs/agents/workflow.md`](docs/agents/workflow.md).

## 8. Localization (EN/AR)

Each feature owns its own ARB files (EN and AR); generate only with `tool/gen_l10n.sh`. Rules:
[`docs/agents/flutter.md`](docs/agents/flutter.md).

## 9. Product invariants (from the spec)

- Chat attachments accept **only images (JPG, PNG, HEIC) and `.pdf`**. Reject everything else (.docx, .txt, .xlsx, audio, video) with a clear validation message. Validate on the client by MIME type; the server validates again.
- Exported PDFs must be **flattened and read-only**: no form fields, no interactive inputs, no editable blocks.
- Contract documents are sensitive. Never log contract contents, and never commit real or sample personal contracts.
- Uploaded files are **never stored**: Flask keeps them in a temp folder only until the analysis job ends, then deletes them. Only the analysis JSON is stored. Never log file names, contract text, analysis text or AI responses; log ids and error codes.
- Test only with made-up contracts: the Gemini free tier may use prompts to improve Google's products.
- Keys and config files (`backend/.env`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, service-account JSON) are git-ignored and shared privately. Commit only `*.example` files with placeholders.

## 9.1 Tooling: where things live

`tool/gen_l10n.sh`, CI and test commands: [`docs/agents/workflow.md`](docs/agents/workflow.md).

## 10. Never do

- Destructive commands: `rm -rf` outside your lane's folders, `git reset --hard`, `git push --force` (or `--force-with-lease`), `git clean -fd`, `git checkout .`. Do not rewrite history of pushed commits.
- Edit generated files: `*.g.dart`, `*.freezed.dart`, generated l10n classes, the `l10n.dart` registry. Regenerate with the project tooling instead.
- Touch `android/`, `ios/`, or other platform runner folders (`web/`, `macos/`, `linux/`, `windows/`).
- Refactor, rename, move, reformat, or "clean up" anything outside the task scope. Format only the files you changed (`dart format <your files>`), never `dart format .` on the repo. No drive-by fixes: note them under "Observed issues" in your task file instead.
- Edit protected paths (section 3), import from other features, or add/upgrade packages (`flutter pub add`, `flutter pub upgrade`).
- Merge PRs or push to branches other than your task branch.
- If `flutter pub get` changes `pubspec.lock`, do not commit it; tell the dev.

## 11. Definition of done

The checklist is in [`docs/agents/workflow.md`](docs/agents/workflow.md). Run all of it before you say a
task is done.

## 12. When unsure

If the task is ambiguous, spans several features, or seems to need a protected change: **ask before coding.** A short question is cheaper than a conflicting branch.
