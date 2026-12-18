# AGENTS.md — Aqdy (عقدي)

> Single source of truth for every AI coding agent on this repo (Claude Code, Antigravity, Cursor, Copilot, Codex, ...).
> Tool-specific files (`CLAUDE.md`, `GEMINI.md`, `.cursor/rules`, ...) only point here. Read this file fully before acting.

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

Your lane is the **Owns** list of your dev's section in [`docs/team-plan.md`](docs/team-plan.md) (section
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

## 5. Task workflow (mandatory, in order)

1. **Who and branch.** Know your dev and their section (0.2). Run `git branch --show-current`.
   - If it is not the branch for this task (section 2, e.g. `feature/<feature>/<task>`), first update `develop` (`git checkout develop`, `git pull`), then create and switch to a new branch from it: `git checkout -b feature/<feature>/<task>`. `develop` is the integration branch.
   - If the working tree has uncommitted changes you did not make, **stop and ask**. Do not stash, reset, or discard anything.
2. **Plan.** Copy `docs/tasks/_TEMPLATE.md` to `docs/tasks/<branch>.md` (use the branch name as the path, e.g. `docs/tasks/feature/auth/login.md`). Fill in the goal, the files you expect to touch (scope declaration), the steps, and a **TODO checklist**. If a needed file falls outside your lane, handle it via section 4 before coding.
   - **Any task that builds or changes a screen or widget:** first read your screen's section in
     [`docs/ui-design.md`](docs/ui-design.md) (plus its rules and "Differences on every screen") and open
     every frame it links in `docs/ui/` (look at the images). Fill the task file's **UI reference**
     section: the frames, the layout you will build, and the items you skip. `ui-design.md` wins over the
     frames; anything a frame shows that `ui-design.md` does not list is not built. If something is unclear
     or missing, ask the dev before coding.
3. **Tests first.** Write the tests for the task before the implementation, and confirm they fail for the right reason.
4. **Implement step by step.** After **each** step:
   - run the checks for what you touched (both if both): Flutter: `flutter analyze` and the feature's tests (`flutter test test/features/<feature>/`); backend: `pytest` inside `backend/`;
   - tick the TODO item in `docs/tasks/<branch>.md`,
   - commit (Conventional Commits, section 7),
   - **push the task branch** (`git push -u origin <branch>`).
5. **Finish.** Run the definition of done (section 10), then open a **draft** PR if the dev wants one. Never merge.

## 6. Code conventions

**Architecture** (per feature):

```
lib/features/<feature>/
├── data/          # datasources, models (DTOs), repository implementations
├── domain/        # entities, abstract repositories, use cases (pure Dart)
├── presentation/  # bloc|cubit/, pages/, widgets/
└── l10n/          # <feature>_en.arb, <feature>_ar.arb
```

- Dependencies point inward: `presentation` -> `domain` <- `data`.
- **Never import code from another feature.** If you need something shared, use what exists in `shared/` or `core/`; if it does not exist, propose it (section 4).
- Follow the existing error-handling pattern in `lib/core/error/`. Do not invent a new one.
- Bloc/Cubit classes depend on use cases or repositories, never on Dio, Firebase, etc. Blocs never call other Blocs.
- Add a use case only when it holds real logic or combines repositories; otherwise call the repository.

**State management:**

- **Cubit by default.** Use **Bloc** only when you need events, debounce/throttle, or event traceability.
- States are **sealed classes extending `Equatable`**, handled with exhaustive `switch`.
- Use `BlocBuilder` for UI, `BlocListener` for one-off side effects, `BlocSelector`/`buildWhen` to limit rebuilds.

**Tests:**

- Mirror `lib/` under `test/features/<feature>/`.
- Every new Bloc/Cubit and every new use case gets tests. Use the test libraries already in `pubspec.yaml` (propose additions via section 4).

**Backend (`backend/`, Python 3.12+, Flask):**

- Follow the feature-sliced layout in [`docs/architecture.md`](docs/architecture.md), "Flask backend": `app/core/` plus one folder per feature in `app/features/`, each exposing a `bp` Blueprint that `create_app()` registers by itself. Routes stay thin; Gemini, PDF, FCM and file handling live in the feature's `services/`.
- A backend feature may import another feature's models and public service functions, never edit its files. Shared functions (`check_and_count`, the FCM functions) are mocked from their signatures in `architecture.md` until their owner's code merges.
- Migrations: one Alembic chain. A migration touches only your feature's tables; before merging, its `down_revision` points at the latest migration on `develop` (fix it in a new commit).
- Database changes only through Alembic migrations (SQLAlchemy models). Never edit an applied migration; add a new one.
- Every endpoint matches `docs/api-contract.md` exactly (paths, fields, error codes); every analysis is validated against `docs/analysis-schema.md`.
- Settings only from environment variables (`backend/.env` locally). Add each new one to `backend/.env.example` with a placeholder.
- System prompts live in `backend/prompts/*.md`. Changing a prompt's meaning bumps its `version:` line.
- Tests with `pytest` in `backend/tests/`, mirroring `backend/app/`. Never call the real Gemini API or a real database from tests: mock them.
- Add only your own feature's Python packages, pinned, as new lines in `requirements.txt` (new settings: new lines in `.env.example`), and say so in the PR.

**UI:**

- Build screens as [`docs/ui-design.md`](docs/ui-design.md) describes them (layout, data, Skip lists), with
  the frames in `docs/ui/` as the style reference (section 5, step 2).
- No hardcoded colors, text styles, or user-facing strings. Use `Theme.of(context)` and l10n.
- RTL-safe widgets: `EdgeInsetsDirectional`, `AlignmentDirectional`, `start`/`end` instead of `left`/`right`.
- Use skeleton loaders while Markdown/AI responses stream. Keep transitions smooth (60fps target).

## 7. Git rules

- Branch: as in section 2, e.g. `feature/<feature>/<task>`, `backend/<task>` or `core/<task>`. One task = one branch = one small PR into `develop`.
- Commits: **Conventional Commits** with the feature (or `backend`, `core`, `docs`) as scope, e.g. `feat(auth): add login cubit`, `test(backend): cover token check`. Types: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`.
- Commit on your own task branch only. Push the task branch after each step.
- Draft PR allowed. **Never merge**, never push to any other branch.

## 8. Localization (EN/AR)

- Each feature owns `lib/features/<feature>/l10n/<feature>_en.arb` and `<feature>_ar.arb`, with its own generated class `<Feature>L10n` and a `context.<feature>L10n` extension.
- **Never** edit another feature's ARB files or the shared core set (`lib/core/l10n/`). If a string is needed in core, propose it in the PR description and a dev adds it.
- Generate **only** via `tool/gen_l10n.sh` (one `flutter gen-l10n` run per feature). Never hand-edit generated files.
- The delegate registry is generated into `l10n.dart` by that script. Do not edit `app.dart` or hand-edit the registry. If it conflicts on merge, regenerate; do not hand-resolve.
- New feature checklist: create both ARB files, run the script, add the `context.<feature>L10n` extension.
- Every key must exist in **both** EN and AR, each with an `@key` description.

## 9. Product invariants (from the spec)

- Chat attachments accept **only images (JPG, PNG, HEIC) and `.pdf`**. Reject everything else (.docx, .txt, .xlsx, audio, video) with a clear validation message. Validate on the client by MIME type; the server validates again.
- Exported PDFs must be **flattened and read-only**: no form fields, no interactive inputs, no editable blocks.
- Contract documents are sensitive. Never log contract contents, and never commit real or sample personal contracts.
- Uploaded files are **never stored**: Flask keeps them in a temp folder only until the analysis job ends, then deletes them. Only the analysis JSON is stored. Never log file names, contract text, analysis text or AI responses; log ids and error codes.
- Test only with made-up contracts: the Gemini free tier may use prompts to improve Google's products.
- Keys and config files (`backend/.env`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, service-account JSON) are git-ignored and shared privately. Commit only `*.example` files with placeholders.

## 9.1 Tooling: where things live

- `tool/gen_l10n.sh`: the **only** tool script (ARB EN/AR check, `flutter gen-l10n` per feature, delegate registry). Run it; only hh11909 edits it.
- `.github/workflows/ci.yml`: ARB check, l10n generation, `flutter analyze`, `flutter test`, lane check (feature branches, Flutter paths only, warning only: it also warns on your own backend folder until hh11909 updates it; ignore that warning). `release.yml`: signed APK.
- Flutter tests run with plain `flutter test`; there is no test script.
- CI has **no Python job yet**: run `pytest` locally in `backend/` before every backend push.
- `docs/tasks/`: one plan/TODO file per branch. `docs/onboarding.md`: first run on a machine.

## 10. Never do

- Destructive commands: `rm -rf` outside your lane's folders, `git reset --hard`, `git push --force` (or `--force-with-lease`), `git clean -fd`, `git checkout .`. Do not rewrite history of pushed commits.
- Edit generated files: `*.g.dart`, `*.freezed.dart`, generated l10n classes, the `l10n.dart` registry. Regenerate with the project tooling instead.
- Touch `android/`, `ios/`, or other platform runner folders (`web/`, `macos/`, `linux/`, `windows/`).
- Refactor, rename, move, reformat, or "clean up" anything outside the task scope. Format only the files you changed (`dart format <your files>`), never `dart format .` on the repo. No drive-by fixes: note them under "Observed issues" in your task file instead.
- Edit protected paths (section 3), import from other features, or add/upgrade packages (`flutter pub add`, `flutter pub upgrade`).
- Merge PRs or push to branches other than your task branch.
- If `flutter pub get` changes `pubspec.lock`, do not commit it; tell the dev.

## 11. Definition of done

- [ ] All changes are inside your lane (`git diff --stat develop...HEAD` shows only paths in your lane from section 2: your **Owns** list and "Every dev also owns" items, or the docs-lane paths for a `docs/<task>` branch, plus `docs/tasks/<branch>.md`)
- [ ] Tests written first; new Bloc/Cubit/use cases (Flutter) or endpoints/services (backend) covered
- [ ] Flutter: `flutter analyze` is clean and `flutter test test/features/<feature>/` passes
- [ ] Backend: `pytest` passes in `backend/`; endpoints match `docs/api-contract.md`
- [ ] EN and AR strings exist for every new key; no hardcoded strings or colors
- [ ] Screens match their section in `docs/ui-design.md` (layout, light and dark, LTR and RTL); nothing from its Skip lists was built
- [ ] TODO checklist fully ticked; all steps committed and pushed
- [ ] Shared-code proposals (if any) written in the task file and the PR description
- [ ] Draft PR opened only if the dev asked; never merged

## 12. When unsure

If the task is ambiguous, spans several features, or seems to need a protected change: **ask before coding.** A short question is cheaper than a conflicting branch.
