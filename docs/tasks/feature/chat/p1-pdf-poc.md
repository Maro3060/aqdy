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
- [ ] Render: valid PDF; Arabic title and AR labels; EN labels; EN labels over an AR contract; empty lists;
  party balance by index and out of range; long content breaks pages; footer disclaimer; bad `lang` raises.
- [ ] Read-only: no form fields; encrypted, opens without password, print + copy only; random owner password.

## Steps / TODO

Each step ends with: `pytest` in `backend/`, tick here, commit, push.

- [x] 1. EN/AR labels (`labels.py`)
- [x] 2. Markdown to blocks (`markdown.py`) and the new requirements lines
- [ ] 3. Renderer content (`render.py`, fonts, samples)
- [ ] 4. Encrypted, read-only output
- [ ] 5. Eyeball check of sample PDFs (dev checks the Arabic)
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-19: task file added.
