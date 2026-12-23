# Task: fix chat failed-analysis follow-up and duplicate failed send (#140)

- **Branch:** `fix/chat/issue-140-followup-resend`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** Fix the two chat findings in issue #140: block text-only follow-ups in a chat whose
  analysis did not finish and tell the user to attach the contract again, and stop a failed send
  from showing twice after the message is resent.

## Scope declaration

Chat lane:

- `lib/features/chat/presentation/cubit/chat_state.dart`
- `lib/features/chat/presentation/cubit/chat_cubit.dart`
- `lib/features/chat/presentation/chat_messages.dart`
- `lib/features/chat/presentation/widgets/chat_composer.dart`
- `lib/features/chat/presentation/pages/chat_page.dart`
- `lib/features/chat/l10n/chat_en.arb`, `lib/features/chat/l10n/chat_ar.arb`
- `lib/features/chat/l10n/generated/**` (regenerated only with `tool/gen_l10n.sh`)
- `test/features/chat/**`
- `docs/tasks/fix/chat/issue-140-followup-resend.md`

Out of scope: backend (the follow-up rejection is already in `develop`), other features, shared
widgets/core, packages, router. The failed send stays in the composer with its text and files; the
optimistic failed bubble is removed instead of adding a retry bubble.

## UI reference

- Section: `docs/ui-design.md` "Chat" (layout items 3-6: user message, follow-up, input bar) and
  "Rules" / "Differences on every screen".
- Frames looked at: `docs/ui/chat-light-with-drawer.png`, `docs/ui/chat-dark.png`,
  `docs/ui/chat-ar-light-with-drawer.png`.
- Layout I will build:
  - Composer hint line above the input bar when the chat has no finished analysis and the user
    types text without a file: "The review didn't finish. Attach the contract again to start a new
    review." (localized EN/AR, error color like the existing validation hint). The send action stays
    disabled until a file is attached; attaching clears the hint.
  - A failed send does not leave its optimistic user bubble in the message list; the restored text
    and file chips stay in the composer and the error card still shows the failure.
- Skipped (from the Skip list and "Differences on every screen"): model chips, fairness score,
  "Critical" level, clause numbers, clause card top-end icon, sender marketing names and "Verified"
  badge, frame disclaimer wording, benchmark footnote, "Re-audit"/"Copy counter", mic button.
  No visual layout changes beyond the existing hint line.

## Tests to write first

- [x] `chat_cubit_test`: a failed send removes the optimistic user message and restores files and text.
- [x] `chat_cubit_test`: resending the restored message after a failed send adds only one user message.
- [x] `chat_cubit_test`: a text-only follow-up in a reopened chat with a failed analysis is blocked
      with the new composer issue and sends nothing.
- [x] `chat_cubit_test`: a follow-up after a live analysis job failure is blocked the same way.
- [x] `chat_cubit_test`: attaching a contract in a failed-analysis chat clears the issue and starts a
      new analysis on the same chat.
- [x] `chat_page_test`: a failed send leaves no failed bubble and restores the text and file chip;
      resending shows the message once.
- [x] `chat_page_test`: a text-only follow-up in a failed-analysis chat shows the localized hint and
      does not send; attaching a contract clears it and sends.
- [x] `chat_page_test`: the new hint is localized in Arabic (RTL).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit.

- [x] 1. Write the failing tests for both findings.
- [x] 2. Add the failed-analysis composer guard and localized hint (state, cubit, composer, page, ARB).
- [x] 3. Remove the optimistic failed bubble on send failure and restore the composer.
- [x] 4. Regenerate l10n with `tool/gen_l10n.sh chat`.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- On Windows, running `tool/gen_l10n.sh` through WSL rewrites `lib/core/l10n/l10n.dart` with LF line
  endings even when its content is unchanged; reverted that file before committing since it is a
  protected shared path.

## Progress log

- 2026-12-22: branched from `develop` (`9fb332f`), wrote the task file and failing tests.
- 2026-12-22: implemented the failed-analysis composer guard/hint and failed-send bubble removal;
  generated chat l10n with `tool/gen_l10n.sh chat`; `flutter analyze --no-pub` clean,
  `flutter test test/features/chat/` passed (151 tests).
