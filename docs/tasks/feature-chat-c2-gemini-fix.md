# Task: Fix Gemini Service Issues (#32)

## Description
Resolve issues in Gemini service found during review of #14.

## Checklist
- [x] Lazy initialization for `GeminiService`.
- [ ] Correct file attachment in `analyze_contract`.
- [x] Move validation inside retry loop.
- [ ] Fix `party_balance.favors` schema handling.
- [x] Use `utf-8` for prompt files.
- [x] Sanitize logs (remove AI content).
- [ ] Add meaningful unit tests.

## Status
- Branch `feature/chat/c2-gemini-fix` created.
- Lazy init, validation retry loop, prompt encoding, and logging sanitized in `gemini_service.py`.

## Next
1. Investigate and implement file attachment (Gemini File API).
2. Fix schema type handling for `party_balance.favors`.
3. Add unit tests and verify.
