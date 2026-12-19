# Task: F5 real chat endpoints and SSE

- **Branch:** `feature/chat/f5-real`
- **Feature:** `chat`
- **Dev:** Marwan Mohamed (lane: `lib/features/chat/**`, `test/features/chat/**` — Maro3060's section in `docs/team-plan.md`)
- **Goal:** Switch the chat feature from the fake data source to the real contract endpoints when a
  backend is configured: multipart `POST /v1/chats` / `POST /v1/chats/{chat_id}/messages`,
  `GET /v1/jobs/{job_id}/events` through the core SSE reader, and
  `GET /v1/analyses/{analysis_id}/pdf`. Keep the fake source for frontend-only work, preview and
  tests.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/chat/`, `test/features/chat/`, and this file):

- `lib/features/chat/data/datasources/api_chat_data_source.dart` — NEW real data source on the
  shared `Dio` (auth token via the core interceptor) and core `SseReader`; multipart upload, job
  events, PDF bytes, `Accept-Language`
- `lib/features/chat/data/datasources/attachment_file_reader.dart` — NEW reads the bytes of a picked
  attachment from its local `file://` URI
- `lib/features/chat/chat_injection.dart` — register `ApiChatDataSource` when
  `AppConfig.hasBackend`, otherwise `FakeChatDataSource`
- `test/features/chat/data/api_chat_data_source_test.dart` — NEW request/response/error/SSE/PDF tests
- `test/features/chat/data/attachment_file_reader_test.dart` — NEW reader tests
- `test/features/chat/chat_injection_test.dart` — fake vs real registration tests
- `docs/tasks/feature/chat/f5-real.md` — this file

Out of scope (explicitly not touching): `lib/app.dart`, `lib/bootstrap.dart`, `lib/core/**`,
`lib/shared/**`, `lib/features/chat/chat_preview.dart`, ARB files (no UI change), opening saved
chats (`/chat/:id` waits on C6), `pubspec.*`.

## UI reference

None — data layer and DI only; no screen or widget changes.

## Tests to write first

- [x] `sendMessage` starts a new chat with multipart `POST /v1/chats`, sends `text` and repeated
      `files` (name, MIME type, bytes), sends `Accept-Language`, and returns the raw 202 JSON.
- [x] `sendMessage` on an existing chat posts text-only to `POST /v1/chats/{chat_id}/messages`.
- [x] Client guards: new chat without files, empty follow-up, text over 4,000 chars, unsupported
      file type, too many files and too-large total are rejected before any request (matching the
      contract statuses).
- [x] HTTP errors and connection failures map to core `ServerException` / `NetworkException` with
      the status code, and a malformed response maps to `ServerException`.
- [x] `jobEvents` reads `GET /v1/jobs/{job_id}/events` through `SseReader` and yields the events.
- [x] `exportAnalysisPdf` downloads bytes from `GET /v1/analyses/{analysis_id}/pdf` with
      `Accept: application/pdf` and `Accept-Language`; maps 403 `plan_limit_reached`; rejects an
      empty body.
- [x] `AttachmentFileReader` reads bytes from a `file://` URI and rejects missing / non-file URIs.
- [x] DI registers `FakeChatDataSource` without `BASE_URL` and `ApiChatDataSource` with `BASE_URL`.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit (push only after dev verification).

- [x] 1. Write the failing tests for the real data source, attachment file reader and DI switch.
- [x] 2. Implement `AttachmentFileReader`, `ApiChatDataSource` and the DI switch; pass the tests.
- [x] 3. Final: definition of done (AGENTS.md section 11); full analyze and tests.

## Shared-code proposals

No new proposals. The composition-root proposal (`lib/app.dart` + `lib/bootstrap.dart`) is already
recorded in `docs/tasks/feature/chat-page.md` and still pending with hh11909; once it lands, the DI
switch in this task automatically picks the real source when `BASE_URL` is configured.

## Observed issues (not fixed)

- The core `DioExceptionMapper` still drops the contract `error.code`; this task maps HTTP statuses
  to chat codes (already implemented in `chat_failure.dart`), which covers every contract code.
- `AttachmentFileReader` reads `file://` URIs (what the Android/iOS pickers return for cached
  picks). A raw `content://` URI is rejected; `file_picker` copies to the app cache by default.
- The core `SseReader.read` API has no headers parameter, so the job event stream does not send
  `Accept-Language`; send and PDF requests do. A core follow-up could add per-request headers.
- `FakeChatDataSource` still returns `413` for more than 10 files while the backend and
  `ApiChatDataSource` return `400 validation_failed`; preview rejects over-limit selections before
  sending, so this only affects direct fake tests.

## Progress log

- 2026-12-19: task file created from `origin/develop` (`c1ca9da`); wrote failing tests for
  `ApiChatDataSource`, `AttachmentFileReader` and the DI switch.
- 2026-12-19: implemented `AttachmentFileReader`, `ApiChatDataSource` (multipart upload,
  `SseReader` job events, PDF bytes, client guards, core exception mapping) and the DI switch;
  `dart format` on changed files, `flutter analyze` clean, `flutter test test/features/chat/`
  passed (95 tests), full `flutter test` passed (412 tests). Commit kept local per dev request;
  real-backend on-device check still needs `BASE_URL`, Firebase config and the composition-root
  proposal applied.
