# Task: P1 Arabic PDF renderer

- **Branch:** `feature/chat/p1-pdf-poc`
- **Feature:** `chat` (backend `pdf`)
- **Dev:** MazenGomaa
- **Goal:** `render_analysis_pdf(analysis, lang) -> bytes` turns a stored analysis JSON
  (`docs/analysis-schema.md`) into a correct Arabic RTL or English PDF that is flattened and read-only.
  Kept as real code for P2 (P2 adds the route and export counting).

## Scope declaration

- `backend/app/features/pdf/services/__init__.py`, `labels.py`, `markdown.py`, `render.py`
- `backend/app/features/pdf/fonts/` (Tajawal Regular + Bold, `OFL.txt`)
- `backend/tests/features/pdf/` (`conftest.py`, `samples/*.json`, `test_labels.py`, `test_markdown.py`, `test_render.py`)
- New lines in `backend/requirements.txt`: `fpdf2`, `uharfbuzz`, `pypdf`
- This file

Out of scope (explicitly not touching): the route, auth, export counting, DB reads (all P2);
`backend/app/features/pdf/__init__.py` (no blueprint in P1).

## UI reference

None.

## Tests to write first

- [x] Labels: every enum value has an EN and AR label (never the raw value); enum values match the schema.
- [x] Markdown: headings, lists, paragraphs; bold kept, other markup stripped; `--` / `__` stay literal.
- [x] Render: valid PDF; Arabic title and AR labels; EN labels; EN labels over an AR contract; empty lists;
  party balance by index and out of range; long content breaks pages; footer disclaimer; bad `lang` raises.
- [x] Read-only: no form fields; encrypted, opens without password, print + copy only; random owner password.

## Steps / TODO

Each step ends with: `pytest` in `backend/`, tick here, commit, push.

- [x] 1. EN/AR labels (`labels.py`)
- [x] 2. Markdown to blocks (`markdown.py`) and the new requirements lines
- [x] 3. Renderer content (`render.py`, fonts, samples)
- [x] 4. Encrypted, read-only output
- [x] 5. Eyeball check of sample PDFs (agent: joining, RTL order, dates, bold, footer; dev approved the Arabic samples)
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: task file added.
- 2026-12-19: labels (97ca773), Markdown blocks (413fd8d), renderer (0569e6a), read-only (f40cac7). 167 backend tests pass.
- 2026-12-19: notes for P2: in Arabic lines, number runs joined by `-` or `+` (dates like 2027-01-31) are wrapped in
  invisible LTR isolate marks, because the bidi algorithm would otherwise show them as 31-01-2027; copied text keeps
  those marks. Fonts are loaded on every render. Unknown enum values raise `KeyError` (the schema check runs first).
  Encryption is AES-128.
- 2026-12-19: dev approved the sample PDFs; definition of done run (167 tests pass). Note for P2's PR (for F4,
  Maro3060): saving on the phone needs no storage permission if "Download PDF" opens the system "Save as" dialog
  (Android Storage Access Framework, iOS Files) and sharing uses the share sheet; this needs packages, so a pubspec
  proposal.
