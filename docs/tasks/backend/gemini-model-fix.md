# Task: make contract analysis work against the real Gemini API

- **Branch:** `backend/gemini-model-fix`
- **Feature:** `chat` (backend)
- **Dev:** MazenGomaa
- **Goal:** a real (not mocked) contract analysis succeeds. Found by the Render smoke test after #57: every
  analysis job ends `failed` / `ai_failed`.

Two causes, both reproduced locally with the real API and a made-up contract:

1. The request schema puts `anyOf` on `party_balance.favors`. `google-genai==1.5.0` rejects it before the
   request is sent: `AnyOf is not supported in the response schema for the Gemini API`.
2. The model `gemini-3.1-flash` does not exist (404 NOT_FOUND). Follow-up answers use the same name.

Fix: in the request schema only, ask for `favors` as a string (`"balanced"` or the party index as digits),
then turn digits into an int before validation. The stored analysis keeps the shape in
`docs/analysis-schema.md` (`"balanced"` or an integer), so the contract does not change. Use the model
`gemini-flash-latest` (owner's choice) for both calls, from one constant.

## Scope declaration

- `backend/app/features/chat/gemini_service.py`
- `backend/tests/features/chat/test_gemini_service.py`
- this file

Out of scope: upgrading `google-genai`, prompt text, the Gemini timeout.

## UI reference

None.

## Tests to write first

- [x] The request schema has no `anyOf` anywhere; `favors` is a string.
- [x] A response with `favors: "1"` comes back as the int `1`; `"balanced"` stays.
- [x] Analysis and follow-up both call the model `gemini-flash-latest`.

## Steps / TODO

- [x] 1. Tests above, failing for the right reason.
- [x] 2. Fix `gemini_service.py`; full `pytest` passes; real-API check with a made-up contract.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Other models tried while debugging (`gemini-3.5-flash`, `gemini-3.8-flash`) took 90-137 s per analysis,
  at or above `GEMINI_TIMEOUT_MS` (90 s). `gemini-flash-latest` took 15 s. Worth watching if the alias moves.

## Progress log

- 2026-12-19: task file written. Tests first (3 failing for the right reason), then the fix: 209 pass.
  Real API, made-up contract: analysis 15 s, `favors` = 0 (int); follow-up 5 s.
