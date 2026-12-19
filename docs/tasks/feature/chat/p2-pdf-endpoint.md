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
- `backend/tests/features/pdf/test_pdf_routes.py`
- This file

Out of scope (explicitly not touching): the renderer itself (P1), `chat` models and routes (read only:
`Analysis`, `Chat`), `me` limits (called, not changed), the Flutter save/share action (F4, Maro3060).

## UI reference

None.

## Tests to write first

- [x] No token: 401.
- [x] Unknown id, malformed id, another user's analysis: 404, and no export counted.
- [x] Own analysis: 200, `application/pdf`, starts with `%PDF-`, `Content-Disposition: attachment`,
  `Cache-Control: no-store`; one export counted.
- [x] `Accept-Language: ar` gives Arabic labels; `en` and a missing header give English labels.
- [x] Export limit used up: 403 `plan_limit_reached`, count unchanged.
- [x] Renderer fails: 500 `internal`, no export counted.

## Steps / TODO

Each step ends with: `pytest` in `backend/`, tick here, commit, push.

- [x] 1. Route tests (failing first)
- [x] 2. Blueprint, route and export service
- [x] Final: definition of done (AGENTS.md section 11)

Review follow-up (P1 + P2 code review, 2026-12-19):

- [x] 3. Tests first: characters the font lacks (emoji) are dropped; `**` is stripped from headings (a bold
  heading would print un-bold: fpdf2's `**` toggles bold); list items carry their prefix
- [x] 4. Fixes and simplification: drop missing glyphs in `write_text`; one loop for the risk line; remove
  `ENUMS` (tests read the label table), the extra lang check, `_align`, the bool check in `_favors`; list
  items as one block kind with their prefix; drop three overlapping tests
- [ ] Final: definition of done, PR into `develop`

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: task file added.
- 2026-12-19: tests (301470c), route + export service (d5449a2). Test file named `test_pdf_routes.py`: a second
  `test_routes.py` (chat has one) breaks pytest collection. Labels: first supported primary tag in
  `Accept-Language` by weight (`ar-EG` -> `ar`), default `en`. 180 backend tests pass; definition of done run.
- Note for F4 (Maro3060): saving on the phone needs no storage permission if "Download PDF" opens the system
  "Save as" dialog (Android Storage Access Framework, iOS Files) and sharing uses the share sheet. It needs
  packages, so a pubspec proposal.
- 2026-12-19: review follow-up. Kept the `_` split in `_label_language`: Dart's `Locale.toString()` gives
  `ar_EG`. The risk-line rewrite draws byte-identical pages (old vs new content streams compared for both
  samples, both label languages, all three risk levels). 178 backend tests pass.
