# Task: N2 notifications feed endpoints

- **Branch:** `feature/notifications/n2-feed`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Implement the authenticated notifications feed and read endpoints from
  `docs/api-contract.md`: `GET /v1/notifications` (newest-first paged list with derived `title` and
  `unread_count`), `POST /v1/notifications/{notification_id}/read`, and `POST /v1/notifications/read-all`.

## Scope declaration

Files I expect to create/edit (all inside the `notifications` lane):

- `backend/app/features/notifications/routes.py` (add the three feed/read routes)
- `backend/app/features/notifications/services/feed.py` (new: list/title derivation/cursor/read logic)
- `backend/tests/features/notifications/test_feed_routes.py` (new)
- `docs/tasks/feature/notifications/n2-feed.md` (this file)

Out of scope (explicitly not touching): N1 files except the route registration already present, N3 Flutter
notifications UI, chat/reminders callers, migrations (the `notifications` table already exists from B1),
backend core, contracts, other features and protected paths.

Branch note: stacked on `feature/notifications/n1-fcm-devices` (`7f685e5`) because N2 adds routes to the
notifications Blueprint introduced by N1; N1 should merge first.

## UI reference

None. N2 is backend endpoints only (N3 builds the screen).

## Tests to write first

- [ ] Auth: `GET /v1/notifications`, `POST /v1/notifications/{id}/read`, and
      `POST /v1/notifications/read-all` return `401 unauthorized` without a token.
- [ ] Empty feed: returns `200 {"items": [], "unread_count": 0, "next_cursor": null}`.
- [ ] Feed items: only the caller's notifications are returned newest-first with `notification_id`,
      `type`, `chat_id`, `title`, `read`, `created_at` in ISO UTC; `unread_count` counts all of the
      caller's unread notifications.
- [ ] Titles: `analysis_done` uses the chat's latest analysis `contract_title` (null if missing/failure);
      `analysis_failed` is always null; `reminder_due` uses the reminder name and includes `reminder_id`.
- [ ] Paging: default limit 20, `limit` 1..50 (`limit=50` allowed, invalid/zero/negative/>50 -> `400
      validation_failed`), opaque cursor pages without duplicates, `next_cursor` is null on the last page,
      same-timestamp ties are deterministic, and malformed/garbled cursors -> `400 validation_failed`.
- [ ] Mark one read: marks only the caller's notification and returns `204` with an empty body; repeating
      is idempotent; unknown id or another user's notification -> `404 not_found` and unchanged.
- [ ] Mark all read: marks all and only the caller's notifications read, returns `204` with an empty body,
      works when already read or no notifications exist, and does not affect another user.
- [ ] `pytest` in `backend/` passes (the known PGlite concurrency-only failure in
      `tests/features/me/test_me_limits.py` is documented below).

## Steps / TODO

Each step ends with: backend tests, tick here, commit, push.

- [x] 1. Draft this plan and add failing feed/read endpoint tests.
- [ ] 2. Implement feed service and routes; pass focused + full backend tests.
- [ ] 3. Final: definition of done (AGENTS.md section 11), update progress log, commit and push.

## Shared-code proposals

_None expected._ N2 uses the existing `notifications` table (B1) and the notifications Blueprint from N1;
no migration, core or protected file is needed.

## Observed issues (not fixed)

- N2 is stacked on N1 until N1 merges; after N1 merges the N2 branch should show only its own diff.
- Full local backend suite uses the PGlite compatibility server: the pre-existing environment-only
  concurrency test `tests/features/me/test_me_limits.py::test_two_concurrent_calls_with_one_use_left_only_one_passes`
  fails there while all notifications tests pass.

## Progress log

- 2026-12-19: Created branch `feature/notifications/n2-feed` from N1 branch
  `feature/notifications/n1-fcm-devices` (`7f685e5`) and drafted this plan.
- 2026-12-19: Added failing endpoint tests covering auth, feed shape/title derivation, paging/cursors,
  read and read-all; confirmed 26 focused failures before implementation.
