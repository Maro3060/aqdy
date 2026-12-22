# Task workflow, git, tooling and definition of done

Part of [`AGENTS.md`](../../AGENTS.md) (sections 5, 7, 9.1 and 11). Read it before you start a task.

## 5. Task workflow (mandatory, in order)

1. **Who and branch.** Know your dev and their section (0.2). Run `git branch --show-current`.
   - If it is not the branch for this task (section 2, e.g. `feature/<feature>/<task>`), first update `develop` (`git checkout develop`, `git pull`), then create and switch to a new branch from it: `git checkout -b feature/<feature>/<task>`. `develop` is the integration branch.
   - If the working tree has uncommitted changes you did not make, **stop and ask**. Do not stash, reset, or discard anything.
2. **Plan.** Copy `docs/tasks/_TEMPLATE.md` to `docs/tasks/<branch>.md` (use the branch name as the path, e.g. `docs/tasks/feature/auth/login.md`). Fill in the goal, the files you expect to touch (scope declaration), the steps, and a **TODO checklist**. If a needed file falls outside your lane, handle it via section 4 before coding.
   - **Any task that builds or changes a screen or widget:** first read your screen's section in
     [`docs/ui-design.md`](../ui-design.md) (plus its rules and "Differences on every screen") and open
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
5. **Finish.** Run the definition of done (section 11), then open a **draft** PR if the dev wants one. Never merge.

## 7. Git rules

- Branch: as in section 2, e.g. `feature/<feature>/<task>`, `backend/<task>` or `core/<task>`. One task = one branch = one small PR into `develop`.
- Commits: **Conventional Commits** with the feature (or `backend`, `core`, `docs`) as scope, e.g. `feat(auth): add login cubit`, `test(backend): cover token check`. Types: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`.
- Commit on your own task branch only. Push the task branch after each step.
- Draft PR allowed. **Never merge**, never push to any other branch.

## 9.1 Tooling: where things live

- `tool/gen_l10n.sh`: the **only** tool script (ARB EN/AR check, `flutter gen-l10n` per feature, delegate registry). Run it; only hh11909 edits it.
- `.github/workflows/ci.yml`: ARB check, l10n generation, `flutter analyze`, `flutter test`, lane check (feature branches, Flutter paths only, warning only: it also warns on your own backend folder until hh11909 updates it; ignore that warning). `release.yml`: signed APK.
- Flutter tests run with plain `flutter test`; there is no test script.
- `.github/workflows/backend-ci.yml`: `pytest` in `backend/` against a Postgres 16 service, so the tests
  that need `TEST_DATABASE_URL` run there too. Still run `pytest` locally (with the test database) before
  every backend push.
- `docs/tasks/`: one plan/TODO file per branch. `docs/onboarding.md`: first run on a machine.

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
