# Aqdy (عقدي)

An AI contract reviewer for Android and iOS. Users upload photos or PDFs of a contract; Aqdy flags scams,
exploitation and one-sided clauses, checks fairness for both parties, explains the contract in plain
Markdown, keeps a history of each user's contracts, and exports the review as a read-only PDF.
English and Arabic, light and dark themes.

- **App:** Flutter (`lib/`), `flutter_bloc`, feature-first clean architecture.
- **Backend:** Flask (`backend/`), Gemini through `google-genai`, Supabase Postgres.
- **Firebase:** Auth (email and Google sign-in) and push notifications (FCM).

## Docs

| Read | For |
|---|---|
| [`AGENTS.md`](AGENTS.md) | team rules: lanes, branches, tests, l10n (for people and AI agents) |
| [`docs/onboarding.md`](docs/onboarding.md) | first run on a new machine |
| [`docs/architecture.md`](docs/architecture.md) | how the app, Flask, Gemini, Postgres and Firebase fit together |
| [`docs/api-contract.md`](docs/api-contract.md) | every endpoint between the app and Flask |
| [`docs/analysis-schema.md`](docs/analysis-schema.md) | the analysis result, streaming order, system prompts |
| [`docs/team-plan.md`](docs/team-plan.md) | roles and order of work |
| [`aqdy-spec.md`](aqdy-spec.md) | product spec: screens and behavior |

AI agents (Claude Code, Antigravity, Cursor, Copilot) read `AGENTS.md` through `CLAUDE.md`, `GEMINI.md`,
`.cursor/rules/` and `.github/copilot-instructions.md`.

## Setup

Full steps, including Firebase fingerprints and the backend: [`docs/onboarding.md`](docs/onboarding.md).
Short version for the Flutter app:

```
git checkout develop
git pull
flutter pub get
bash tool/gen_l10n.sh
flutter analyze
flutter test
```

You also need `android/app/google-services.json`, shared privately by the Firebase admin (never
committed). Run against a backend with `--dart-define=BASE_URL=<url>` (local Flask on the emulator:
`http://10.0.2.2:5000`).

## Working on a task

Start from the latest `develop`, one branch per task (`feature/<feature>/<task>`, `backend/<task>`, ...),
one small PR back into `develop`. Details in [`AGENTS.md`](AGENTS.md) section 5.

## License

See [`LICENSE`](LICENSE).
