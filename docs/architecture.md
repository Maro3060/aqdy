# Architecture

How Aqdy's parts fit together. Product behavior is in [`aqdy-spec.md`](../aqdy-spec.md); the
app <-> backend contract is in [`api-contract.md`](api-contract.md); the analysis result is in
[`analysis-schema.md`](analysis-schema.md). Team rules are in [`AGENTS.md`](../AGENTS.md).

## Overview

```mermaid
flowchart LR
  App["Flutter app<br/>(Android, iOS)"] -- "HTTPS + Firebase ID token<br/>JSON, uploads, SSE" --> Flask["Flask backend<br/>(backend/)"]
  App -- "sign in" --> FAuth["Firebase Auth"]
  Flask -- "verify token" --> FAuth
  Flask -- "google-genai" --> Gemini["Gemini"]
  Flask -- "SQLAlchemy" --> DB[("Supabase Postgres")]
  Flask -- "push" --> FCM["Firebase Cloud Messaging"]
  FCM --> App
```

- **The app talks only to Flask** (and to Firebase Auth to sign in, and FCM to receive pushes). It never
  calls Gemini or the database directly, and holds no AI or database keys.
- **Flask** checks the Firebase ID token on every request, validates uploads, calls Gemini, stores results
  in Postgres, builds the PDF and sends push notifications.
- **Firebase** is used for Auth (email/password and Google sign-in) and FCM only, on the free Spark plan.
- **Gemini** is called from Flask with the `google-genai` Python SDK.
- **Supabase** is used only as a Postgres database. Only Flask connects to it.

## Main flow: analyzing a contract

1. The user attaches JPG/PNG/HEIC/PDF files and sends. The app checks the MIME type first.
2. The app posts the files to Flask. Flask checks the token, the file types (by content), size and plan
   limits, saves the files to a temp folder, creates a job and answers `202` with a `job_id`.
3. A background worker sends the files and the analysis system prompt to Gemini with the response schema.
4. Flask streams the result to the app as SSE events (`risk`, `clause`, `key_dates`, `explanation`,
   `done`). The app shows a skeleton, then fills in the parts as they arrive.
5. Flask validates the full JSON (one retry), stores it once, then **deletes the uploaded files**.
6. If the app was not connected when the job ended (for example the user backgrounded it), Flask adds a
   notification and sends an FCM push that opens the chat.

Follow-up questions (messages without a file) send the stored analysis and recent chat history to Gemini
with the chat system prompt, and stream back Markdown.

## Data

Stored in Postgres (owned by Flask; tables created with Alembic migrations):

| Table | Holds |
|---|---|
| `users` | Firebase `uid` (key), email, full name, gender, age, locale, plan |
| `usage` | per user and month: scans and exports used |
| `chats` | owner, title, timestamps |
| `messages` | chat, role (user/assistant), kind (analysis/follow_up), text or Markdown, file count |
| `analyses` | chat, message, `schema_version`, `prompt_version`, the analysis as `JSONB`, plus `risk_level` and `contract_type` copied out for filters |
| `jobs` | kind, status (queued/running/done/failed), error code, timestamps |
| `reminders` | user, chat, name, `remind_at` (UTC), sent flag |
| `notifications` | user, type, chat, reminder (for `reminder_due`), read flag |
| `devices` | FCM token, user, platform |

**Not stored anywhere:** the uploaded files (temp folder only, deleted when the job ends), and contract text
beyond the short quotes inside the analysis. Search "by content" searches the analysis text.

**On the device:** login session (Firebase), theme and language (`PreferencesStore`), tokens or secrets
(`SecureStore`). Reminders are not on the device: Flask stores them and sends their pushes.

## Reminders

The app creates, edits and deletes reminders through Flask (`/v1/reminders`). An outside scheduler (for
the testing phase a free cron service; Cloud Scheduler on Cloud Run before launch) calls
`POST /internal/reminders/dispatch` every few minutes with a secret header. Flask finds the due reminders,
sends an FCM push to each of the user's devices, adds a `reminder_due` notification and marks the reminder
sent. The call also wakes the Render server when it sleeps.

## Flutter app

Feature-first clean architecture with `flutter_bloc` (rules in `AGENTS.md` section 6):

```
lib/
├── main.dart, bootstrap.dart, app.dart   # start-up, error handlers, MaterialApp (protected)
├── core/                                 # protected: shared groundwork
│   ├── config/      # AppConfig: ENV and BASE_URL from --dart-define
│   ├── di/          # get_it registrations
│   ├── error/       # exceptions, failures, Result<T>, FailureMapper
│   ├── network/     # DioFactory, ApiClient, DioExceptionMapper
│   ├── services/    # storage (preferences, secure)
│   ├── locale/      # LocaleCubit
│   ├── theme/       # theme extensions (AppBrandColors)
│   └── l10n/        # shared strings + generated delegate registry
├── shared/widgets/                       # protected: reusable widgets
└── features/<feature>/                   # one lane per feature
    ├── data/ domain/ presentation/ l10n/
```

Features: `auth`, `chat`, `history`, `notifications`, `reminders`, `settings`, `subscription`.

Shared groundwork still to build (by the platform lead, in `core/`): router, light/dark themes, Firebase
initialization, a Dio interceptor that adds the Firebase ID token, an SSE stream reader on top of Dio, and
packages for file picking, Markdown, and showing a push while the app is open (local notifications). Features that need them wait for, or propose,
these pieces (`AGENTS.md` section 4).

## Flask backend (`backend/`)

Planned layout (the backend lead sets it up; names may change, the boundaries stay):

```
backend/
├── app/
│   ├── __init__.py     # create_app(), config from environment
│   ├── auth.py         # Firebase ID token check (firebase-admin)
│   ├── routes/         # me, chats, jobs (SSE), analyses (PDF), notifications, devices, reminders, internal
│   ├── services/       # gemini.py, pdf.py, fcm.py, files.py (MIME check, temp files)
│   ├── jobs.py         # background job runner
│   └── models.py       # SQLAlchemy models
├── migrations/         # Alembic
├── prompts/            # system prompts (analysis_system.md, chat_system.md)
├── tests/              # pytest
├── requirements.txt
├── .env.example        # placeholders only; the real .env is git-ignored
└── README.md           # how to run it
```

Settings come from environment variables (`backend/.env` locally, the host's settings in deployment):
database URL, Gemini API key and model name, Firebase project id, path to the Firebase service-account
JSON (FCM only), upload limits, plan limits, the reminder dispatch secret. No setting is hard-coded.

## Environments (testing phase)

| | Local dev | Shared test |
|---|---|---|
| Flask | each dev's PC (`flask run`, venv) | Render free plan (sleeps after 15 min idle; first request takes 30-60 s) |
| Database | each dev's own free Supabase project | one shared Supabase project |
| Gemini | each dev's own AI Studio key (free tier) | a team AI Studio key in Render's settings |
| Firebase | the one shared project (Spark) | same |

- Flutter devs who do not run Flask point `BASE_URL` at the shared test backend.
- **Test with made-up contracts only.** The Gemini free tier may use prompts to improve Google's products.
- Before launch: Flask moves to Cloud Run, Gemini moves to Vertex AI (paid, no training on our data), and
  background jobs get a real queue. These are hosting and configuration changes; the API contract stays.

Setup steps per machine: [`onboarding.md`](onboarding.md).

## Security and privacy

- All app <-> Flask traffic is HTTPS outside local development. Every `/v1` request needs a valid Firebase
  ID token; users see only their own data.
- Files are checked by MIME type in the app and again by content in Flask. Only JPG, PNG, HEIC and PDF.
- Uploaded files are deleted when the job ends. Never log contract text, analysis text, file names or AI
  responses; log ids and error codes only.
- Keys live only in environment variables or git-ignored files. Committed `*.example` files hold
  placeholders.
- Exported PDFs are flattened and read-only.

## Tooling and CI

- `tool/gen_l10n.sh`: the only tool script. Checks EN/AR ARB parity, runs `flutter gen-l10n` per feature,
  rebuilds the delegate registry.
- `.github/workflows/ci.yml`: ARB check, l10n generation, `flutter analyze`, `flutter test`, lane check.
  `release.yml`: builds the signed APK.
- CI has **no Python job yet**: backend tests run locally with `pytest` until one is added.
