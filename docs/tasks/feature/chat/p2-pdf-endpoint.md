# Task: P2 PDF export endpoint

- **Branch:** `feature/chat/p2-pdf-endpoint` (branched from `feature/chat/p1-pdf-poc`: it needs the P1 renderer;
  the PR shows the P1 commits until PR #48 merges)
- **Feature:** `chat` (backend `pdf`)
- **Dev:** MazenGomaa
- **Goal:** `GET /v1/analyses/{analysis_id}/pdf` as in `docs/api-contract.md`: the user's own analysis as a
  flattened, read-only PDF, labels from `Accept-Language`, one export counted per download
  (`check_and_count(user_id, "export")`, `403 plan_limit_reached` when used up).

## Scope declaration

- `backend/app/features/pdf/__init__.py` (the `bp` Blueprint, `/v1/analyses`)
- `backend/app/features/pdf/routes.py`
- `backend/app/features/pdf/services/export.py`
- `backend/tests/features/pdf/test_routes.py`
- This file

Out of scope (explicitly not touching): the renderer itself (P1), `chat` models and routes (read only:
`Analysis`, `Chat`), `me` limits (called, not changed), the Flutter save/share action (F4, Maro3060).

## UI reference

None.

## Tests to write first

- [ ] No token: 401.
- [ ] Unknown id, malformed id, another user's analysis: 404, and no export counted.
- [ ] Own analysis: 200, `application/pdf`, starts with `%PDF-`, `Content-Disposition: attachment`,
  `Cache-Control: no-store`; one export counted.
- [ ] `Accept-Language: ar` gives Arabic labels; `en` and a missing header give English labels.
- [ ] Export limit used up: 403 `plan_limit_reached`, count unchanged.
- [ ] Renderer fails: 500 `internal`, no export counted.

## Steps / TODO

Each step ends with: `pytest` in `backend/`, tick here, commit, push.

- [ ] 1. Route tests (failing first)
- [ ] 2. Blueprint, route and export service
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: task file added.
