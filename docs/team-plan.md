# Team plan

Status: **proposed**. The split and order below are a starting point; names are filled in when the team
agrees.

## How we work

- Everyone starts from the latest `develop`, after the owner gives the green light that the docs are ready.
- One task = one branch = one small PR into `develop`, merged when done (no big merge at the end).
  hh11909 merges. Branch names and lanes: [`AGENTS.md`](../AGENTS.md).
- Changes to [`api-contract.md`](api-contract.md) or [`analysis-schema.md`](analysis-schema.md) need the
  backend and Flutter devs who use them to agree, in their own small PR, before code depends on them.

## Roles (6 devs)

| # | Role | Name | Owns |
|---|---|---|---|
| 1 | Flutter platform lead | _tbd_ | shared groundwork in `lib/core/`, `lib/shared/`, `app.dart`, `pubspec.yaml`: router, themes, locale, Firebase init, packages, Dio token interceptor, SSE reader. Then `settings` and `subscription`. Reviews shared-code proposals. |
| 2 | Backend core | _tbd_ | Flask skeleton, token check, upload and MIME check, Gemini call + prompts + schema validation, chats/analyses/history endpoints, plan limits. |
| 3 | Backend async and output | _tbd_ | job runner + SSE, FCM push, notifications and devices endpoints, Arabic PDF export, Render deploy (Cloud Run before launch). |
| 4 | Flutter chat | _tbd_ | `chat`: chat screen, attachments, streaming analysis view (risk, clause cards, Markdown), follow-ups, PDF export action. |
| 5 | Flutter auth + history | _tbd_ | `auth` first (login, sign-up, Google), then `history` (drawer list, search, filter chips). |
| 6 | Flutter notifications + reminders | _tbd_ | `reminders` first (device-only, local notifications, suggestions from `key_dates`), then `notifications` (feed, push handling, open chat). |

## Order

1. **Contract first (about 2 days):** dev 2 and dev 4 review `api-contract.md` and `analysis-schema.md`
   and settle any change. Others start meanwhile on work that does not depend on it.
2. **Day 1 in parallel:**
   - Dev 1: router, themes, Firebase init, token interceptor (others need these).
   - Dev 2: Flask skeleton, token check, `GET /v1/me`.
   - Dev 3: Arabic PDF proof of concept (riskiest unknown: right-to-left text, shaping, flattening).
   - Dev 4: chat UI with fake data that follows the schema.
   - Dev 5: auth screens.
   - Dev 6: reminders (no backend needed).
3. **Critical path (backend):** contract -> Flask skeleton -> Gemini analysis endpoint -> job runner + SSE ->
   FCM push -> notification opens the chat -> end-to-end test on a real phone.

Payments stay stubbed in v1 (UI only).

## Rough size

- Flask core: 1-2 weeks. Async jobs, PDF, limits: 2-3 weeks.
- Flutter groundwork: about 1 week. Whole app: 4-6 weeks for one person, less in parallel.
