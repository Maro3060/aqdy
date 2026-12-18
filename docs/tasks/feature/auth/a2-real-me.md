# Task: A2 auth on the real /v1/me

- **Branch:** `feature/auth/a2-real-me`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** The auth screens read and save the profile through the real `GET/PUT /v1/me` when the app has a
  `BASE_URL`, and the app shows them: signed-out users land on login, and the A1 shared-code proposals 1-4
  are applied (the owner asked to apply them here instead of proposing them).

## Scope declaration

- `lib/features/auth/**`, `test/features/auth/**`, this file.
- Shared (owner's OK, PR labelled `shared-change`): `lib/app.dart`, `lib/main.dart`, `lib/bootstrap.dart`,
  `lib/core/router/app_router.dart`, `lib/core/router/app_routes.dart`, `test/core/router/app_router_test.dart`,
  `test/widget_test.dart`.

Out of scope: sign-out, account deletion, `PUT /v1/me/plan`, usage/plan in the app (settings, subscription),
the Google "G" asset (owner: keep the plain "G").

## UI reference

None (no screen changes).

## Decisions

- Without `BASE_URL` (frontend-only dev) the fake profile data source stays in use, so the screens still work
  with no backend. With `BASE_URL` the real one is used.
- Redirect: signed out on any page except login and sign-up -> `/login`. A signed-in user is **not** pushed
  off login/sign-up by the router: the pages navigate themselves after the profile check (home or complete
  profile). A router redirect there would race that check (proposal 2 as written did).
- The redirect logic lives in the auth feature (`authRedirect`); `AppRouter` only gains generic `redirect` and
  `refreshListenable` parameters, so core still never imports a feature.
- `AuthRepository.currentUser` gives the signed-in state synchronously, so the first frame does not flash login.

## Tests to write first

- [x] `ApiProfileDataSource`: GET parses the profile; PUT sends only the given fields in snake_case; server
      errors pass through.
- [x] DI: fake data source without `BASE_URL`, real one with it; `AuthSession` registered.
- [x] `AuthSession`: starts from `currentUser`, notifies on sign-in/out changes only.
- [x] `authRedirect`: signed out -> `/login` except on login/sign-up; signed in -> no redirect.
- [x] `AppRouter`: applies `redirect` and re-runs it when `refreshListenable` fires.
- [x] `App`: signed out starts on login; signed in starts in the shell.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. `ApiProfileDataSource` on `ApiClient` for `GET/PUT /v1/me`.
- [x] 2. DI picks real or fake; `currentUser` + `AuthSession` + `authRedirect`; `AppRoutes.completeProfile`.
- [x] 3. Shared wiring: `AppRouter` redirect/refresh, `app.dart`, `main.dart`, `bootstrap.dart`.
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

A1's proposals 1-4 are applied in this branch by the owner's decision (see Scope). Proposal 5 dropped: plain "G".

## Observed issues (not fixed)

- A user who signs in and closes the app on complete profile reopens at home with an incomplete profile (the
  start route does not check the profile). Small follow-up if it matters: check the profile on start.
- Testing on a phone against the local backend needs `--dart-define=BASE_URL=http://10.0.2.2:5000` (emulator)
  or the D1 Render URL; without it the app keeps the fake profile source.

## Progress log

- 2026-12-18: plan; real data source (d88a6c4); DI, session, redirect (ad36bbd); shared wiring.
