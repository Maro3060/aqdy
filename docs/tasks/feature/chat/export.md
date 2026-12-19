# Task: export analysis as PDF

- **Branch:** `feature/chat/export`
- **Feature:** `chat`
- **Dev:** Marwan Mohamed (lane: `lib/features/chat/**`, `test/features/chat/**` — Maro3060's section in `docs/team-plan.md`)
- **Goal:** Add the F4 **Export PDF** action to the chat's analysis card. Once a streamed analysis
  finishes and has an `analysis_id`, tapping Export PDF downloads
  `GET /v1/analyses/{analysis_id}/pdf` through the chat repository/data source and saves the bytes
  with the system save dialog (`file_picker`'s `saveFile`, already an approved dependency). The
  button shows progress while exporting, disables concurrent taps, confirms with a localized
  snackbar when saved, and shows the existing localized error card on failure/plan limit. Cancelling
  the save dialog is silent. Works on the fake data source for preview; the real HTTP data source
  stays for F5.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/chat/`, `test/features/chat/`, and this file):

- `lib/features/chat/domain/repositories/pdf_file_saver.dart` — save-dialog abstraction
  (`PdfFileSaver`)
- `lib/features/chat/domain/repositories/chat_repository.dart` — `exportPdf(analysisId)`
- `lib/features/chat/data/datasources/chat_data_source.dart` — `exportAnalysisPdf(analysisId)`
- `lib/features/chat/data/datasources/fake_chat_data_source.dart` — tracks created analysis ids and
  returns a valid flattened one-page PDF for them, `404` for unknown ids
- `lib/features/chat/data/datasources/file_picker_pdf_saver.dart` — `FilePickerPdfSaver` over
  `FilePicker.saveFile` with `application/pdf`
- `lib/features/chat/data/repositories/chat_repository_impl.dart` — maps bytes/failures
- `lib/features/chat/presentation/cubit/chat_state.dart` — `isExportingPdf`
- `lib/features/chat/presentation/cubit/chat_cubit.dart` — `exportPdf(analysisId)` orchestration
  (download → save)
- `lib/features/chat/presentation/widgets/analysis_message_view.dart` — Export PDF action row
- `lib/features/chat/presentation/pages/chat_page.dart` — passes export state/callback, snackbar
- `lib/features/chat/chat_injection.dart`, `lib/features/chat/chat_preview.dart` — DI/preview wiring
- `lib/features/chat/l10n/chat_en.arb`, `lib/features/chat/l10n/chat_ar.arb` — `exportPdf`,
  `exportPdfSaved` + regenerate via `tool/gen_l10n.sh chat`
- `test/features/chat/**` — cubit, repository, fake source, saver, page/widget, DI tests
- `docs/tasks/feature/chat/export.md` — this file

Out of scope (explicitly not touching): `lib/app.dart`, `lib/bootstrap.dart`, `lib/shared/**`,
`lib/core/**`, `pubspec.*` (no new packages; `file_picker` is already approved), the real HTTP
chat/SSE data source (F5), backend code (the PDF endpoint already exists on `develop`).

## UI reference

From `docs/ui-design.md`, section "Chat (Maro3060, F1-F4)":

- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png`
- Layout I will build: inside the existing analysis card, after the Markdown explanation, an action
  row with an outlined **Export PDF** button (download icon + localized label), shown only once the
  analysis is complete and has an `analysis_id`. While exporting, the button is disabled and shows a
  small progress indicator in place of the icon. Tapping opens the system save dialog; a saved file
  shows a localized snackbar; errors use the existing inline error card.
- Skipped (from the Skip list and "Differences on every screen"): the frame's "Copy Counter" and
  "Re-audit" action buttons, model chips, OCR line, fairness score, "Critical" level, clause numbers,
  "Aqdy Legal Intelligence"/"Verified", frame's disclaimer wording, benchmark footnote, mic button.
  The header export action waits for the route-set header title/actions (the shell does not expose
  them to routes yet), so the action stays in the card's action row per `ui-design.md` item 4.

## Tests to write first

- [x] Cubit: `exportPdf` downloads bytes, saves with a `.pdf` file name, toggles `isExportingPdf`,
      and returns true; cancel returns false without setting `errorCode`.
- [x] Cubit: repository failure sets the mapped `errorCode` and returns false; saver exception sets
      `ChatErrorCode.unknown`; a second export while exporting is ignored.
- [x] Repository: `exportPdf` returns the bytes and maps server/network errors to chat codes.
- [x] Fake data source: `exportAnalysisPdf` returns valid `%PDF-` bytes for a created analysis and
      throws `404` for an unknown id.
- [x] Saver: `FilePickerPdfSaver` returns true when a URI is returned, false on cancel, forwards
      file name and bytes.
- [x] Widget: Export PDF hidden while streaming / without `analysis_id`; appears after `done`;
      tapping downloads + saves, shows spinner while pending, success snackbar; failure shows the
      localized error card (plan limit); cancel shows no snackbar/error; Arabic label renders RTL.
- [x] DI: `PdfFileSaver` is registered and the cubit factory resolves.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push (push only after dev verification).

- [x] 1. Add domain/data PDF export plumbing and DI (`PdfFileSaver`, `FilePickerPdfSaver`,
      `ChatDataSource.exportAnalysisPdf`, fake PDF bytes, `ChatRepository.exportPdf`) + tests.
- [x] 2. Add `isExportingPdf` / `ChatCubit.exportPdf` + tests.
- [x] 3. Add the Export PDF action row to the analysis card, page snackbar/error wiring, EN/AR ARB
      keys + l10n regeneration, widget tests.
- [x] 4. Final: definition of done (AGENTS.md section 11); emulator preview not run (no Android
      emulator/device connected during this session).

## Shared-code proposals

_None for this task._ The composition-root registration of `chatRoutes` and
`registerChatDependencies` in `lib/app.dart` / `lib/bootstrap.dart` is already proposed in
`docs/tasks/feature/chat-page.md`; it is still pending and out of scope here.

## Observed issues (not fixed)

- The route-shell header does not yet expose a per-route title or actions to features (the
  `ui-design.md` note says Export PDF moves to the header once the route can set header actions).
  The action row inside the analysis card is built per the spec for now.
- `DioExceptionMapper` still drops the contract `error.code`; error mapping stays status-based until
  the core fix lands (already reported in `docs/tasks/feature/chat-page.md`).
- The real `GET /v1/analyses/{analysis_id}/pdf` data-source call and auth token wiring remain part
  of F5; F4 uses the fake data source with a valid local PDF.

## Progress log

- 2026-12-19: task file created; read `docs/ui-design.md` "Chat", the three chat frames, the API
  contract PDF section, and the merged `develop` code.
- 2026-12-19: wrote failing tests first (cubit, repository, fake data source, saver, page/widget,
  DI), then implemented the export flow, `FilePickerPdfSaver`, localized Export PDF action row and
  generated chat l10n. Verified: `flutter analyze` clean; `flutter test test/features/chat/` 81
  passed; full `flutter test` 398 passed. Definition of done checked. Commits stay local until the
  dev verifies and asks to push.
