# Task: Clone FormData before 401 retry for uploads (#131 item 9)

- **Branch:** `core/retry-formdata-upload`
- **Feature:** `core` (network)
- **Dev:** hh11909
- **Goal:** A `FormData` body cannot be sent twice (Dio 5.11.1 single-use). Clone it before the 401 retry so chat uploads retry successfully with a fresh token.

## Scope declaration

Files I expect to create/edit:

- `lib/core/network/firebase_auth_interceptor.dart` — clone `FormData` before `dio.fetch(options)` in the retry path.
- `test/core/network/firebase_auth_interceptor_test.dart` — add FormData 401→200 retry test; verify multipart body readable on both attempts and fresh token on attempt 2.
- `docs/tasks/core/retry-formdata-upload.md` — this file.

Out of scope (explicitly not touching):

- `onRequest` token-attachment flow (unchanged).
- Single-retry marker and non-retry behavior (unchanged).

## UI reference

None.

## Tests to write first

- [ ] FormData with a text field + `MultipartFile.fromBytes(...)`, 401 on attempt 1, 200 on attempt 2: both requests made, attempt 2 has fresh bearer token, both attempt bodies readable (filename/bytes/fields), no `StateError`.
- [ ] Existing JSON retry test still passes.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [ ] 1. Write failing FormData retry test.
- [ ] 2. Clone `FormData` before `dio.fetch(options)` in retry path.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.

## Progress log

- 2026-12-22: Branched `core/retry-formdata-upload` from `develop` (`c37f36d`); plan written.