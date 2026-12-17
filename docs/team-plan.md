# Team plan

Status: **proposed**. Names are filled in when the team agrees.

## How we work

- Everyone starts from the latest `develop`, after the owner gives the green light that the docs are ready.
- One task = one branch = one small PR into `develop`, merged when done (no big merge at the end).
  hh11909 merges. Branch names and lanes: [`AGENTS.md`](../AGENTS.md).
- Changes to [`api-contract.md`](api-contract.md) or [`analysis-schema.md`](analysis-schema.md) need the
  backend and Flutter devs who use them to agree, in their own small PR, before code depends on them.

## Roles (6 devs)

| # | Role | Name | Owns |
|---|---|---|---|
| 1 | Flutter platform lead | hh11909 | shared groundwork in `lib/core/`, `lib/shared/`, `app.dart`, `pubspec.yaml` (tasks G1-G5 below). Then `settings` and `subscription`. Reviews shared-code proposals. |
| 2 | Backend core | _tbd_ | Flask skeleton, token check, upload and MIME check, Gemini call + prompts + schema validation, chats/analyses/history endpoints, plan limits. |
| 3 | Backend async and output | _tbd_ | job runner + SSE, FCM push, notifications and devices endpoints, reminders endpoints + dispatch, Arabic PDF export, Render deploy (Cloud Run before launch). |
| 4 | Flutter chat | _tbd_ | `chat`: chat screen, attachments, streaming analysis view (risk, clause cards, Markdown), follow-ups, PDF export action. |
| 5 | Flutter auth + history | _tbd_ | `auth` first (login, sign-up, Google), then `history` (drawer list, search, filter chips). |
| 6 | Flutter notifications + reminders | _tbd_ | `reminders` first (list, create/edit modal, suggestions from `key_dates`), then `notifications` (feed, push handling, open chat). |

## Rule: nobody waits on a person

The contract is the only hard gate. After it, **every dev codes against the docs, never against another
dev's unfinished work**:

- **Flutter features** put a fake data source in their own `data/` (for example
  `data/datasources/fake_chat_remote_data_source.dart`) that returns JSON exactly as in `api-contract.md`.
  The repository and Cubits do not know it is fake. When the endpoint is live, add the real data source and
  switch one registration. Fakes stay for tests.
- **Backend** mocks Gemini, Firebase and FCM in tests (as `AGENTS.md` requires anyway), so each service is
  built and tested alone.
- **Shared groundwork** that is not there yet: build the page and its Cubit now and test them with widget
  tests; plug it in when the piece lands. Never copy core logic into a feature to get around it.

## Gate 0: the contract (owner, before the green light)

PR #9 merged into `develop`: `api-contract.md`, `analysis-schema.md`, the prompts. Nothing below starts
before it. After it, a contract change is a small `docs/` PR, not a blocker.

## What each dev can start on day 1

| Dev | Starts on day 1 (needs nothing) | Later waits on | Until then, uses |
|---|---|---|---|
| 1 | G1 router | none | - |
| 2 | B1 Flask skeleton, token check, `GET/PUT/DELETE /v1/me` | none | - |
| 3 | B5 Arabic PDF proof of concept from a sample analysis JSON (riskiest unknown); then B3 job runner + SSE with a fake job | B1 to mount routes | a local Flask app of their own until B1 merges |
| 4 | `chat` pages and Cubits: attachments with MIME check, risk card, clause cards, Markdown view, skeletons | G4 SSE reader, G3 token | fake data source that emits schema-shaped events from a sample analysis |
| 5 | `auth` pages and Cubits (login, sign-up, Google) on `firebase_auth` | G1 router (to place the screens), B1 `/v1/me` | fake profile data source |
| 6 | `reminders` pages and Cubits: list (upcoming/past), create/edit modal, `key_dates` suggestions | B6 reminders endpoints | fake reminders data source with the reminder JSON |

## Shared groundwork order (dev 1, one small PR each)

Each one merged unblocks the features below it. Keep them small so they merge fast.

| Task | What | Unblocks |
|---|---|---|
| G1 | Router + one route list per feature (a feature exposes its routes; dev 1 adds one line to register it) | every feature showing its screens in the app |
| G2 | Light and dark themes (`ThemeData` from `AppBrandColors`) | pixel-final screens (features use `Theme.of(context)` from day 1) |
| G3 | Dio interceptor that adds the Firebase ID token, retries once on `401` with a fresh token | every real API call |
| G4 | SSE reader on top of Dio (events in, typed stream out, reconnect) | `chat` streaming, live analysis |
| G5 | Packages: file picking, Markdown, local notifications (shows a push while the app is open), FCM token handling | `chat` attachments and Markdown, `notifications` |

Until G1 lands, features test their pages with widget tests (`test/helpers/localized_app.dart`).

## Backend order

| Task | Dev | What | Needs |
|---|---|---|---|
| B1 | 2 | Flask skeleton, config, DB models + first migration, token check, `/health`, `/v1/me` | Gate 0 |
| B2 | 2 | Uploads + MIME check, Gemini call, schema validation, `POST /v1/chats`, history and analysis endpoints, plan limits | B1 |
| B3 | 3 | Job runner + `GET /v1/jobs/{id}/events` (SSE); tested with a fake job, then wired to B2 | B1 |
| B4 | 3 | FCM service, `/v1/devices`, `/v1/notifications`, push when a job ends | B1 (built with a mocked FCM) |
| B5 | 3 | Arabic PDF export, `GET /v1/analyses/{id}/pdf` | proof of concept: nothing; endpoint: B1 |
| B6 | 3 | `/v1/reminders` CRUD + `POST /internal/reminders/dispatch` | B1, B4's FCM service |
| B7 | 3 | Deploy to Render, outside scheduler for B6 | B1 |

B3, B4 and B5 only need B1, not B2: dev 3 is never waiting on Gemini work. The only long chain left is
B1 -> B2 -> (B3 wired) -> end-to-end on a real phone.

```mermaid
flowchart LR
  G0["Gate 0: contract merged"] --> B1
  G0 --> G1
  B1 --> B2
  B1 --> B3
  B1 --> B4
  B1 --> B6
  B4 --> B6
  B2 --> E2E["End-to-end on a real phone"]
  B3 --> E2E
  B4 --> E2E
  G1 --> G3 --> G4 --> E2E
```

## Switching from fakes to real (integration)

When a backend task merges and is deployed to the shared test backend, the Flutter dev who uses it adds the
real data source in a small PR. In order: `/v1/me` (dev 5), reminders (dev 6), chats + SSE (dev 4),
history (dev 5), notifications + devices (dev 6), PDF (dev 4).

Payments stay stubbed in v1 (UI only).

## Rough size

- Flask core: 1-2 weeks. Async jobs, PDF, limits, reminders: 2-3 weeks.
- Flutter groundwork: about 1 week. Whole app: 4-6 weeks for one person, less in parallel.
