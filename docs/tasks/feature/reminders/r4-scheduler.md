# Task: R4 — outside scheduler calling reminder dispatch on the shared test backend

- **Branch:** `feature/reminders/r4-scheduler`
- **Feature:** `reminders`
- **Dev:** `8asmalaHesham`
- **Goal:** An external free cron scheduler calls `POST /internal/reminders/dispatch` on the shared
  Render test backend every few minutes with the `X-Dispatch-Secret` header, so due reminders are pushed
  and marked sent (and the sleeping Render server is woken by the call). No app code changes.

> **Blocked on:** R1 (`feature/reminders/r1-crud`) and R2 (`feature/reminders/r2-dispatch`) must merge into
> `develop` and be deployed on Render before the endpoint exists there (verified 2026-12-19:
> `POST https://aqdy.onrender.com/internal/reminders/dispatch` returns `404 not_found`). The Render
> environment must also have `REMINDERS_DISPATCH_SECRET` set (Render settings belong to the backend lead);
> the secret is shared privately and never committed or written in this task file. The external cron
> account/job is created outside the repo by the dev.

## Scope declaration

Files I expect to create/edit (must all be inside `backend/app/features/reminders/**`,
`backend/tests/features/reminders/**`, this task file, and allowed own-feature lines in
`backend/.env.example` / `backend/requirements.txt`):

- `docs/tasks/feature/reminders/r4-scheduler.md` (plan, external scheduler setup, verification record)

No app code or backend tests on this branch: the dispatch endpoint is delivered by R2
(`POST /internal/reminders/dispatch`, header `X-Dispatch-Secret`, env `REMINDERS_DISPATCH_SECRET`).
R4 is the outside scheduler configuration and verification on the shared test backend.

Out of scope (explicitly not touching):

- `backend/app/features/reminders/**` and `backend/tests/features/reminders/**` (R1/R2 logic; no changes needed)
- `backend/README.md` (protected, D1 scope; proposal below, not applied)
- Render dashboard / environment variables (backend lead; secret shared privately)
- the external cron service account/job (dev, outside the repo)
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

External scheduler configuration (confirmed by the dev on 2026-12-19; job created outside the repo):

- Service: [cron-job.org](https://cron-job.org) (free plan, no account limit for one job)
- URL: `https://aqdy.onrender.com/internal/reminders/dispatch` (HTTPS only)
- Method: `POST`, empty body (`Content-Type` is not read by the route)
- Header: `X-Dispatch-Secret: <REMINDERS_DISPATCH_SECRET from Render settings>`; never put the secret in
  the URL/query string, repo, task file or screenshots
- Schedule: every 5 minutes *(tunable; docs say "every few minutes (tunable)")*
- Timeout: cron-job.org closes the connection after 30 s. If Render is cold (first call after a deploy or
  restart), that first run may be recorded as a timeout while the call still wakes the server and runs the
  dispatch; the 5-minute cadence keeps it warm afterwards, so later runs return quickly. Optionally enable
  cron-job.org's failure email.
- In the cron-job.org console: create the job with the values above, save, and check "History" for the
  response body (`{"dispatched": ...}`) and status. The secret stays in the header only.

## Tests to write first

No new code, so no new automated tests. Operational verification checks, run on the shared test backend:

- [ ] Render deploy from `develop` includes R2: `POST /internal/reminders/dispatch` without header or with
  wrong secret -> `401 unauthorized`; with the valid secret -> `200 {"dispatched": 0}` (or expected count)
- [ ] Scheduler job fires on schedule; run history shows `200` (first run after idle may take 30-60 s)
- [ ] End-to-end with a made-up reminder on a test account: due reminder produces one `reminder_due`
  notification + FCM push, flips to `sent: true` / `past`; the next run returns `dispatched: 0` (no
  duplicate); test rows cleaned up afterwards
- [ ] No secret, reminder name or contract text appears in the repo, task file, URL query or logs

## Steps / TODO

Each step ends with: checks for what was touched, tick here, commit, push.

- [x] 1. Create `feature/reminders/r4-scheduler` from updated `develop`, confirm `.env` is ignored and
  `backend/.venv` exists, write this task plan.
- [ ] 2. Wait for R1 and R2 to merge into `develop` and deploy on Render; backend lead sets
  `REMINDERS_DISPATCH_SECRET` in Render settings; confirm the live endpoint rejects missing/wrong secrets
  (`401`) and accepts the valid secret (`200`).
- [ ] 3. Create the external cron-job.org job (dev) to POST the dispatch URL every 5 minutes with the
  `X-Dispatch-Secret` header; record the job's schedule and first runs in this file (never the secret).
- [ ] 4. Run the end-to-end verification checklist above on the shared test backend, record results and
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
- [ ] Shared-code proposals: `backend/README.md` Render environment setting documented below.
- [ ] No PR opened unless the dev asks; never merged.

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

### Proposal: list `REMINDERS_DISPATCH_SECRET` in the Render settings table

- File: `backend/README.md` ("Deploy (Render)" settings table)
- Why: R4 requires the secret to be set in Render's environment; README lists the other Render environment
  variables but omits this one. R2 already added the placeholder to `backend/.env.example` (own lane).

```diff
-| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY` |
+| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY`, `REMINDERS_DISPATCH_SECRET` (matches the outside scheduler's `X-Dispatch-Secret` header) |
```

## Observed issues (not fixed)

Problems noticed outside the task scope. Reported, not touched.

- 2026-12-19: live `POST https://aqdy.onrender.com/internal/reminders/dispatch` returns `404 not_found`;
  Render builds from `develop` and R1/R2 are not merged yet.
- R1 and R2 branches are based on `4a7996d` and are behind `develop` after the latest pull (`ebf2dd8`);
  they need to merge/update on their own branches before R4 can verify on Render.
- `REMINDERS_DISPATCH_SECRET` must be set in Render's environment before the scheduler can work; the
  value is not in the repo (only the placeholder in `backend/.env.example` on R2) and must be shared
  privately with the dev.
- Free cron services vary in timeout/plan limits; Render cold starts take 30-60 s, so confirm the chosen
  service tolerates that (or note that the call still wakes Render and the endpoint runs).

## Progress log

- 2026-12-19: Step 1 completed — read `AGENTS.md`, `docs/agents/lanes.md`, `workflow.md`, `backend.md`,
  `docs/team-plan.md` (`8asmalaHesham` section), `docs/api-contract.md`, `docs/architecture.md`,
  `backend/README.md`, `docs/onboarding.md`, and the R2 task doc; confirmed `develop` = `origin/develop` at
  `ebf2dd8`, working tree clean, `backend/.env` ignored, `backend/.venv` present, no existing R4 branch;
  created `feature/reminders/r4-scheduler` from `develop` and wrote this plan.
- 2026-12-19: Dev chose cron-job.org every 5 minutes for the outside scheduler; recorded its URL, method,
  header, schedule and the 30 s timeout / Render cold-start behavior above. The job itself is still to be
  created after R1/R2 merge, the Render deploy, and `REMINDERS_DISPATCH_SECRET` being set on Render.
