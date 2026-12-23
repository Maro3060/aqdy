# Task: onboarding, pointing the app at the backend

- **Branch:** `docs/onboarding-backend-url`
- **Feature:** docs
- **Dev:** MazenGomaa
- **Goal:** `docs/onboarding.md` says how to run the app against the shared Render backend and a local
  Flask (USB phone with `adb reverse`, emulator), all through `--dart-define=BASE_URL`.

## Scope declaration

- `docs/onboarding.md`
- this file

Out of scope: `backend/README.md` (its "Deploy (Render)" section already covers the service settings).

## UI reference

None.

## Tests to write first

None (docs only). Checked: `https://aqdy.onrender.com/health` returns `{"status":"ok"}`; the HTTPS rule
and the 15 s connect timeout match `lib/core/config/app_config.dart` and `lib/core/network/dio_factory.dart`.

## Steps / TODO

- [x] 1. New section 5 "Pointing the app at the backend"; section 4 points Flutter-only devs to it.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._

## Progress log

- 2026-12-18: section 5 added.
