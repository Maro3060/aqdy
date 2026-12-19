# Task: R4 — scheduler for reminder dispatch on the shared test backend

- **Branch:** `feature/reminders/r4-scheduler`
- **Feature:** `reminders`
- **Dev:** `8asmalaHesham`
- **Goal:** Something calls `POST /internal/reminders/dispatch` on the shared Render test backend every few
  minutes with the `X-Dispatch-Secret` header, so due reminders are pushed and marked sent. The team lead
  wants **Render only** (no third-party cron service), so this task documents the two Render-only options
  and their trade-offs instead of configuring cron-job.org. No app code changes unless Option B is chosen.

> **Blocked on:** R1 (`feature/reminders/r1-crud`) and R2 (`feature/reminders/r2-dispatch`) are **merged**
> into `origin/develop` (`c944b3d` #69 and `363ee20` #70, 2026-12-19), but Render is still serving an older
> build: `/health` returns `200`, while `POST /internal/reminders/dispatch` (with and without a
> `X-Dispatch-Secret` header) and `GET /v1/reminders` all return `404 not_found` (checked 2026-12-19). The
> service needs to redeploy from the merged `develop` (backend lead) before anything can be verified. The
> Render environment must also have `REMINDERS_DISPATCH_SECRET` set (Render settings belong to the backend
> lead); the secret is shared privately and never committed or written in this task file.

## Scope declaration

Files I expect to create/edit (must all be inside `backend/app/features/reminders/**`,
`backend/tests/features/reminders/**`, this task file, and allowed own-feature lines in
`backend/.env.example` / `backend/requirements.txt`):

- `docs/tasks/feature/reminders/r4-scheduler.md` (plan, Render-only scheduler options, verification record)

No app code or backend tests on this branch: the dispatch endpoint is delivered by R2
(`POST /internal/reminders/dispatch`, header `X-Dispatch-Secret`, env `REMINDERS_DISPATCH_SECRET`).
R4 is the scheduler choice and verification on the shared test backend, using Render only.

Out of scope (explicitly not touching):

- `backend/app/features/reminders/**` and `backend/tests/features/reminders/**` (R1/R2 logic; no changes needed
  unless Option B below is chosen, which also needs a shared-code change in `backend/app/__init__.py`)
- `backend/README.md` (protected, D1 scope; proposal below, not applied)
- Render dashboard / service and environment settings (backend lead; secret shared privately)
- third-party cron services (dropped: team lead wants Render only)
- `backend/.env` (never read or edited), `docs/api-contract.md`, `docs/architecture.md` (protected; already
  define the scheduler behavior), R3 Flutter screen/push tap handling

## UI reference

None (backend ops/scheduler configuration task).

## Contract and design notes

From `docs/api-contract.md` ("Reminders -> Sending"), `docs/architecture.md` ("Reminders", "Environments")
and R2:

- `POST /internal/reminders/dispatch` is not an app endpoint and requires no Firebase bearer token.
- Header `X-Dispatch-Secret` must equal the `REMINDERS_DISPATCH_SECRET` environment setting (constant-time
  compare, fail closed). Missing, wrong or unconfigured secret returns `401 unauthorized`.
- Success returns `200 {"dispatched": <number of reminders claimed>}`; no due reminders -> `dispatched: 0`.
- Each due reminder (`sent=false`, `remind_at <= now` in UTC) is claimed atomically, then gets one
  `reminder_due` notification and FCM push per device with data
  `{"type": "reminder_due", "chat_id": ..., "reminder_id": ..., "notification_id": ...}`, push copy in the
  user's stored locale, then stays `sent: true`. Overlapping calls cannot double-send.
- The call also wakes the sleeping Render free instance (first request after 15 min idle takes 30-60 s).
- Logs contain only ids and error types, never reminder names or contract text.

## Render-only scheduling options (team lead decision, 2026-12-19)

No third-party cron service (cron-job.org was dropped): the scheduler must live inside Render, next to the
existing web service `aqdy.onrender.com`. Two ways to do that:

### Option A — Render Cron Job (separate paid service) — recommended

- A Render **Cron Job** service runs a command on a cron schedule (`*/5 * * * *` = every 5 minutes) from
  this repo:
  `curl -fsS --max-time 90 -X POST -H "X-Dispatch-Secret: $REMINDERS_DISPATCH_SECRET" https://aqdy.onrender.com/internal/reminders/dispatch`
- The secret lives in the cron job's environment (or a shared environment group), never in the repo or
  the command line shown in docs/screenshots.
- Render guarantees at most one run of a job at a time (*single-run guarantee*); run history and logs are
  on the service's *Runs* page.
- Matches `docs/architecture.md` and `docs/api-contract.md`: an outside scheduler calls the endpoint.

Trade-offs:

- **Paid.** Cron jobs are not available on Free instances; billing is prorated per second with a
  **minimum of $1/month per cron job service** (<https://render.com/docs/cronjobs>).
- One more Render service for the backend lead to create and own, and `REMINDERS_DISPATCH_SECRET` must be
  set on it as well as on the web service (an environment group avoids drift).
- Every run wakes the sleeping free web service (~1 min spin-up), so the first run after idle is slow; the
  `--max-time 90` covers that and later runs are fast.

### Option B — in-process loop in the web service (free)

- A background thread started with the app calls the dispatch every N minutes (e.g. 5) while the process
  is alive, using `dispatch_due_reminders()` directly (or `http://localhost:$PORT/internal/reminders/dispatch`).
- No extra Render service and no extra cost.

Trade-offs:

- **Pauses whenever the free web service sleeps.** Free web services spin down after 15 minutes without
  inbound traffic and the loop dies with the process. Due reminders are dispatched only after the next
  inbound request wakes the service, so pushes can arrive late. They are not lost: `sent=false` rows stay
  due and the next run claims them.
- **Needs a protected change.** The loop has to start in `create_app()` (`backend/app/__init__.py`), which
  `backend/README.md` says never to edit ("Never edit `app/__init__.py` or `app/core/`"), so it is a
  shared-code proposal to the backend lead, not something this lane can implement alone.
- Runs inside the gunicorn process: today one worker (`--threads 8`, no `--workers`), so one loop; a future
  `--workers > 1` would start one loop per worker. The atomic claim in R2 prevents double sends; the extra
  runs are wasted queries.
- Deploys and restarts kill the loop until the process is back; there is no external run history, only app
  logs. It also deviates from the documented "outside scheduler calls the endpoint" design (protected docs).

### Recommendation

Option A. It keeps the design in `docs/architecture.md` / `docs/api-contract.md` unchanged, needs no app
code, and works independently of app traffic. It costs the $1/month minimum. If the team will not pay it,
Option B is the free fallback and needs a backend-lead change in `create_app()` plus accepting late pushes
while the service is asleep. The team lead picks; this task records the choice and verifies whichever is
chosen.

## Tests to write first

No new code, so no new automated tests. Operational verification checks, run on the shared test backend:

- [ ] Render deploy from `develop` includes R2: `POST /internal/reminders/dispatch` without header or with
  wrong secret -> `401 unauthorized`; with the valid secret -> `200 {"dispatched": 0}` (or expected count)
- [ ] Scheduler runs: Option A -> the cron job's *Runs* page shows `200` and the `{"dispatched": ...}` body
  (first run after idle may take 30-60 s); Option B -> the app log shows the loop run, and a due reminder is
  dispatched on the first request after the service wakes
- [ ] End-to-end with a made-up reminder on a test account: due reminder produces one `reminder_due`
  notification + FCM push, flips to `sent: true` / `past`; the next run returns `dispatched: 0` (no
  duplicate); test rows cleaned up afterwards
- [ ] No secret, reminder name or contract text appears in the repo, task file, URL query or logs

## Steps / TODO

Each step ends with: checks for what was touched, tick here, commit, push.

- [x] 1. Create `feature/reminders/r4-scheduler` from updated `develop`, confirm `.env` is ignored and
  `backend/.venv` exists, write this task plan.
- [ ] 2. Wait for the Render deploy of the merged R1/R2 (`develop`), then backend lead sets
  `REMINDERS_DISPATCH_SECRET` in Render settings; confirm the live endpoint rejects missing/wrong secrets
  (`401`) and accepts the valid secret (`200`).
- [ ] 3. Team lead chooses Option A or Option B; record the choice and its settings here (never the secret).
  For Option B, land the `create_app()` proposal below first.
- [ ] 4. Set up the chosen scheduler (cron job service, or the loop once merged) and record its schedule and
  first runs in this file.
- [ ] 5. Run the end-to-end verification checklist above on the shared test backend, record results and
  observations, tick DoD, commit and push this task branch.
- [ ] Final: definition of done (AGENTS.md section 11).

## Definition of done

- [ ] All changes are inside the reminders lane (this task file only; external actions documented).
- [ ] Tests/verification: live dispatch endpoint and scheduled run verified against the shared test backend
  (recorded below).
- [ ] Backend: no code changed here; existing reminders `pytest` unaffected (rerun in `backend/` before
  finishing if any code/doc check needs it).
- [ ] EN/AR strings and UI checks: not applicable (no UI).
- [ ] TODO checklist fully ticked; all steps committed and pushed to `feature/reminders/r4-scheduler`.
- [ ] Shared-code proposals: `backend/README.md` Render environment setting (and, only for Option B, the
  `create_app()` loop) documented below.
- [ ] No PR opened unless the dev asks; never merged.

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

### Proposal: list `REMINDERS_DISPATCH_SECRET` in the Render settings table

- File: `backend/README.md` ("Deploy (Render)" settings table)
- Why: R4 requires the secret to be set in Render's environment; README lists the other Render environment
  variables but omits this one. R2 already added the placeholder to `backend/.env.example` (own lane).

```diff
-| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY` |
+| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY`, `REMINDERS_DISPATCH_SECRET` (matches the Render cron job's `X-Dispatch-Secret` header) |
```

### Proposal (only if Option B is chosen): start the dispatch loop in `create_app()`

- File: `backend/app/__init__.py` (protected; "Never edit `app/__init__.py` or `app/core/`")
- Why: the free in-process loop has to be started once per process at app creation. The loop helper itself
  would live in the reminders lane (`backend/app/features/reminders/services/`), so the protected diff is
  one import and one call.

```diff
 from app.features import register_features
+from app.features.reminders.services.dispatch import start_dispatch_loop
...
     register_features(app)
+    if not app.config.get("TESTING"):
+        start_dispatch_loop(app)
```

(Exact shape to be agreed with the backend lead; tests must stay off.)

## Observed issues (not fixed)

Problems noticed outside the task scope. Reported, not touched.

- 2026-12-19: live checks against `https://aqdy.onrender.com`: `/health` -> `200 {"status":"ok"}`, but
  `POST /internal/reminders/dispatch` (with and without `X-Dispatch-Secret`) and `GET /v1/reminders` ->
  `404 not_found`. R1 and R2 are merged into `origin/develop` (`c944b3d` #69, `363ee20` #70), so Render is
  serving a build from before those merges: the web service needs to redeploy from the merged `develop`.
- `REMINDERS_DISPATCH_SECRET` must be set in Render's environment before the scheduler can work; the
  value is not in the repo (only the placeholder in `backend/.env.example` on R2) and must be shared
  privately with the dev.
- Free Render web services spin down after 15 minutes idle, which is what makes Option B's in-process loop
  pause; Option A's cron job is paid (minimum $1/month). There is no free Render-only option that runs
  unattended while the service sleeps.

## Progress log

- 2026-12-19: Step 1 completed — read `AGENTS.md`, `docs/agents/lanes.md`, `workflow.md`, `backend.md`,
  `docs/team-plan.md` (`8asmalaHesham` section), `docs/api-contract.md`, `docs/architecture.md`,
  `backend/README.md`, `docs/onboarding.md`, and the R2 task doc; confirmed `develop` = `origin/develop` at
  `ebf2dd8`, working tree clean, `backend/.env` ignored, `backend/.venv` present, no existing R4 branch;
  created `feature/reminders/r4-scheduler` from `develop` and wrote this plan.
- 2026-12-19: Dev chose cron-job.org every 5 minutes for the outside scheduler; recorded its URL, method,
  header, schedule and the 30 s timeout / Render cold-start behavior above. The job itself is still to be
  created after R1/R2 merge, the Render deploy, and `REMINDERS_DISPATCH_SECRET` being set on Render.
- 2026-12-19: Team lead changed the decision: **Render only**, no third-party cron service. Replaced the
  cron-job.org setup with the two Render-only options (paid Render Cron Job vs. free in-process loop) and
  their trade-offs; recommended Option A. Fetched `origin` and confirmed R1 (`c944b3d`) and R2
  (`363ee20`) are merged into `origin/develop`, but the live service still answers `404` for both
  `/v1/reminders` and `/internal/reminders/dispatch` (`/health` `200`), so it has not redeployed the
  merged code yet. Recorded that as the current blocker.
