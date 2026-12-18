# Task: token check without a credentials file

- **Branch:** `backend/b2-token-check-fix`
- **Feature:** backend core (`app/core/auth.py`)
- **Dev:** MazenGomaa
- **Goal:** `require_auth` works when `FIREBASE_CREDENTIALS` is empty, as `.env.example` promises
  ("needed for FCM only").

## Bug

With `FIREBASE_CREDENTIALS` empty, `firebase_admin.initialize_app(None, ...)` falls back to Application
Default Credentials. On a machine without them (every dev PC), building the auth client raises
`DefaultCredentialsError`, so every `/v1` request with a token is a 500. Found while testing A2 on a phone.
The tests missed it because they mock `_verify`.

## Fix

Without a credentials file, use a credential that returns `AnonymousCredentials`. Verifying an ID token
needs only the project id and Google's public certs.

## Scope declaration

- `backend/app/core/auth.py`, `backend/tests/core/test_auth.py`, this file.

## Tests to write first

- [x] No credentials file and no ADC: a bad token is a 401, not a 500 (failed with 500 before the fix).

## Steps / TODO

- [x] 1. Test, fix, `pytest` (123 passed).
- [x] 2. Checked on a phone: A2 sign-up -> `PUT /v1/me` 200 against the local backend.
- [x] Final: definition of done.

## Observed issues (not fixed)

- `app/features/chat/routes.py` builds `GeminiService()` at import time, and it raises when `GEMINI_API_KEY`
  is not set. So the whole backend (and the whole `pytest` run) fails to start without that key, even for
  `/v1/me`. `GEMINI_API_KEY` is also missing from `backend/.env.example`. For the chat owner: create the
  client on first use, and add the key to `.env.example`.

## Progress log

- 2026-12-18: test + fix + phone check.
