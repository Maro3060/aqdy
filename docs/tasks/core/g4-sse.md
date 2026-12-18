# Task: G4 Dio SSE reader

- **Branch:** `core/g4-sse`
- **Feature:** `core`
- **Dev:** hh11909
- **Goal:** Add a Dio-based SSE client that parses job events into a typed stream and reconnects after interrupted connections without reconnecting after terminal events.

## Scope declaration

Files expected to create/edit (all in the `hh11909` lane):

- `lib/core/network/sse_event.dart` (new)
- `lib/core/network/sse_reader.dart` (new)
- `lib/core/di/injection.dart`
- `test/core/network/sse_reader_test.dart` (new)
- `test/core/di/injection_test.dart`
- `docs/tasks/core/g4-sse.md`

Out of scope: packages, contracts, backend, feature folders, generated files, global Dio timeout changes, event IDs/`Last-Event-ID`, replay caching, and deduplication.

## API

```dart
SseEvent({required String name, required Map<String, dynamic> data})

SseReader(
  Dio dio,
  DioExceptionMapper mapper, {
  int maxReconnects = 3,
  Duration reconnectDelay = const Duration(seconds: 1),
})

Stream<SseEvent> read(
  String path, {
  Map<String, dynamic>? queryParameters,
})
```

The parser stays private in `sse_reader.dart`. Tests use a zero reconnect delay.

## Tests to write first

- [x] Request uses GET, path/query, SSE headers, and streaming response type; events are ordered and `done` closes without reconnect.
- [x] Fragmented UTF-8 Arabic, CRLF, comments, multiline data, and multiple events per chunk parse correctly.
- [x] Malformed/non-object JSON surfaces `ServerException` without reconnecting or exposing payload text.
- [x] Premature EOF reconnects to the same request and continues through `done`.
- [x] Retryable Dio failures reconnect; exhausted retries surface `NetworkException` and stop requests.
- [x] An `error` event is emitted then closes without reconnecting.
- [x] A bad HTTP response uses `DioExceptionMapper` and does not reconnect.
- [x] Cancelling the subscription prevents further reconnects.
- [x] DI registers `SseReader` lazily; resolving it without `BASE_URL` throws `StateError`.

## Steps / TODO

Each step ends with checks, ticking this file, commit, and push.

- [x] 1. Create the branch and task plan.
- [x] 2. Add SSE reader tests and confirm they fail for missing types; implement the reader.
- [x] 3. Add DI coverage and register `SseReader` lazily.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Pre-existing untracked `devtools_options.yaml` was left untouched.
- `gh` is unavailable; open a draft PR only if requested.

## Progress log

- 2026-12-18: branch created from `develop` at `6cedcbd`; task plan written (`4de2bf9`).
- 2026-12-18: tests written first and failed on the missing SSE types; implemented the event model and reader. Focused tests passed (10) and `flutter analyze` is clean; committed (`d40977a`) and pushed.
- 2026-12-18: DI registration test failed first; registered `SseReader` lazily. Core DI/network tests passed (37) and `flutter analyze` is clean; committed (`0840983`) and pushed.
- 2026-12-18: final checks — full `flutter test` passed (166), `flutter analyze` clean, `git diff --check` clean; all six changed paths are in the `hh11909` lane.
