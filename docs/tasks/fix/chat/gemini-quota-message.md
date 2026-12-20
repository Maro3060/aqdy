# Task: say when the Gemini daily quota resets

- **Branch:** `fix/chat/gemini-quota-message`
- **Feature:** `chat` (Flutter and backend), contract update
- **Dev:** MazenGomaa
- **Goal:** When Gemini's daily free-tier quota is used up, the chat says so and shows the local time it
  resets, instead of "Too many requests", which looked like a server fault.

Gemini's 429 lists a `QuotaFailure` violation; the per-day one has a `quotaId` containing `PerDay`
(seen 2026-12-21: `GenerateRequestsPerDayPerProjectPerModel-FreeTier`, limit 20). Daily quotas reset at
midnight Pacific time (the 429's `RetryInfo.retryDelay` matched it). The reset is computed from
`jobs.updated_at`, so no migration is needed.

## Scope declaration

- Backend: `gemini_service.py` (`is_daily_quota`, `next_quota_reset`), `services/__init__.py`
  (`quota_exhausted` job code), `routes.py` (`retry_at` on the error event), tests.
- `docs/api-contract.md`: `quota_exhausted` with `retry_at`; `rate_limited` wording.
- Flutter chat: `ChatErrorCode.quotaExhausted`, `ChatErrorEvent.retryAt`, `ChatState.quotaResetAt`,
  `ChatErrorCard` shows the reset as a local time; ARB `errorQuotaExhausted(At)`, clearer
  `errorRateLimited`; tests.

Shared change (contract), approved by the owner (develop fix, edit shared code directly).

## Steps / TODO

- [x] 1. Backend tests, then code; `pytest` (442 pass)
- [x] 2. Flutter tests, then code; `flutter analyze`, `flutter test` (810 pass)
- [x] Final: definition of done

## Shared-code proposals

_None._ (Contract edited directly, see scope.)

## Observed issues (not fixed)

- The free tier allows only 20 analysis/follow-up requests per day for this model.
