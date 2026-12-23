# Task: Real history/notifications integration

- **Branch:** `feature/history-notifications/h-n-integration`
- **Feature:** `history-notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Switch history and notifications from fake to real `ApiClient` data sources behind `AppConfig.hasBackend`, following the same pattern as the chat feature. History real data source was already on `develop` (H1 merged); notifications real data source added here (N1/N2 backend merged, N3 Flutter merged into this branch).

## Scope declaration

Files created/edited (inside `lib/features/history/`, `lib/features/notifications/`, `test/features/history/`, `test/features/notifications/`, `lib/core/l10n/`, or this file):

- `lib/features/notifications/data/datasources/api_notifications_data_source.dart` — real `GET /v1/notifications`, `POST /v1/notifications/{id}/read`, `POST /v1/notifications/read-all`
- `lib/features/notifications/notifications_injection.dart` — register real/fake via `AppConfig.hasBackend`
- `lib/features/notifications/notifications_routes.dart` — from N3 merge (no changes)
- `lib/core/l10n/l10n.dart` — added `NotificationsL10n.delegate` (merge conflict resolution with develop)
- `test/features/notifications/data/datasources/api_notifications_data_source_test.dart` — mock HTTP tests for real data source
- `docs/tasks/feature/history-notifications/h-n-integration.md` — this task file

Out of scope (explicitly not touching):

- `lib/app.dart`, `lib/bootstrap.dart`, `lib/core/di/injection.dart` (protected — composition-root registration is proposed, not applied)
- `lib/features/chat/**`, `lib/features/reminders/**` (other features)
- `pubspec.*`
- Backend changes (H1/N1/N2 backend are separate features, already merged)

## UI reference

None (integration task; no new UI — N3 UI was merged into this branch).

## Tests to write first

- [x] `ApiNotificationsDataSource` maps `GET /v1/notifications` response (success)
- [x] `ApiNotificationsDataSource` sends `limit` and `cursor` query params
- [x] `ApiNotificationsDataSource` rejects malformed responses (`invalid_response`)
- [x] `ApiNotificationsDataSource` `POST /v1/notifications/{id}/read` with encoded ID
- [x] `ApiNotificationsDataSource` `POST /v1/notifications/read-all`
- [x] `ApiNotificationsDataSource` passes endpoint exceptions through

## Steps / TODO

Each step ends with: `flutter analyze` + `flutter test`, tick here, commit, push.

- [x] 1. Create branch and task file from template; read `docs/architecture.md` integration section
- [x] 2. Explore H1 backend on `develop` (response shape, error format) and existing chat `ApiClient` pattern
- [x] 3. Merge N3 Flutter feature into integration branch (resolve `l10n.dart` conflict)
- [x] 4. Implement `ApiNotificationsDataSource` (real `GET /v1/notifications`, read, read-all)
- [x] 5. Update `notifications_injection.dart` to register real/fake via `AppConfig.hasBackend`
- [x] 6. Write tests for `ApiNotificationsDataSource`; confirm they pass
- [x] 7. Final: definition of done (AGENTS.md section 11); `flutter analyze` clean; feature tests pass

## Shared-code proposals

### Proposal: register notifications feature in composition root

- File: `lib/bootstrap.dart` or `lib/app.dart` (protected)
- Why: `registerNotificationsDependencies(GetIt)` needs to be called from the composition root so `NotificationsCubit` is available. Currently only called nowhere — the feature's routes/cubit are not wired into `AppShell`.
- Do not edit protected files; propose exact diffs to hh11909 in the PR description.

### Proposal: N1/N2 real endpoints now on `develop`

- N1/N2 backend merged to `develop`. Notifications real data source is behind `AppConfig.hasBackend` — will be selected automatically once `AppConfig` is configured with a real backend.

## Observed issues (not fixed)

- `registerNotificationsDependencies` is not called from `lib/app.dart` or `lib/bootstrap.dart` (protected). The notifications cubit/routes are not wired into `AppShell` yet. Propose to hh11909.

## Progress log

- 2026-12-20: Created branch `feature/history-notifications/h-n-integration` from `develop` (`a91aade`); drafted this task file.
- 2026-12-20: Merged `feature/notifications/n3-screen` into integration branch; resolved `lib/core/l10n/l10n.dart` merge conflict.
- 2026-12-20: Implemented `api_notifications_data_source.dart` (real `GET /v1/notifications`, read, read-all).
- 2026-12-20: Updated `notifications_injection.dart` with `AppConfig.hasBackend` fake/real selection.
- 2026-12-20: Wrote `api_notifications_data_source_test.dart` (8 tests); all pass.
- 2026-12-20: `flutter analyze` clean; `flutter test` 685 passed.