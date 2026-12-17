# Task: shared widgets (header, bottom nav, chat composer)

- **Branch:** `feature/shared/widgets`
- **Feature:** `shared`
- **Dev:** marwa
- **Goal:** Provide the shared shell widgets (`AppHeader`, `AppBottomNav`,
  `AppChatInputBar`) and the shared UI atoms the feature screens build against
  (`AppPrimaryButton`, `AppTextField`, `AppNotificationCard`), each covered by
  widget tests.

## Scope declaration

- `lib/shared/widgets/**`
- `test/shared/**`
- this file

Out of scope (explicitly not touching): `lib/app.dart`, `lib/core/**`,
`lib/features/**`, any feature ARB file, `android/**`, `pubspec.yaml`.

## Tests

- [x] `AppBottomNav` renders labels, highlights the current item, reports taps
- [x] `AppHeader` renders brand/badge/language/help, fires callbacks, no overflow in RTL
- [x] `AppChatInputBar` renders hint/send/mic/attach, has no inner input border,
      reports send and attach, no overflow in RTL, keeps send disabled until the
      field has a non-whitespace character, stays above the keyboard
- [x] `AppPrimaryButton` renders the label and arrow, reports taps, renders inert
      when disabled, uses the brand gradient + stadium shape, mirrors in RTL
- [x] `AppTextField` renders hint/leading icon, feeds the controller, is filled
      and rounded, uses primary for focus and error for errors, obscures, RTL-safe
- [x] `AppNotificationCard` renders title/timestamp/message/action, hides the
      optional parts, reports card and action taps without bubbling, is rounded
      and outlined by theme colors, RTL-safe

## Steps / TODO

- [x] 1. Fix `AppBottomNav` import (`flutter/material.dart` -> `material_ui`) so it
      shares `MaterialLocalizations` with the app shell; add tests
- [x] 2. Add `AppHeader` (sparkle mark, "Aqdy AI", language pill, help action)
- [x] 3. Add `AppChatInputBar` (floating pill: send, mic, borderless field, attach)
- [x] 4. Theme: reverted at the dev's request (blue theme removed)
- [x] 5. Add `AppPrimaryButton` (brand gradient, stadium, disabled state, RTL)
- [x] 6. Add `AppTextField` (filled, rounded, leading icon, focus/error borders)
- [x] 7. Add `AppNotificationCard` (title, timestamp, message, pill action)
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

### Proposal: shared string set for the shared widgets

- Files: `lib/core/l10n/` (protected) — e.g. `shared_en.arb` / `shared_ar.arb`
- Why: `AppHeader`, `AppBottomNav`, `AppChatInputBar` and `AppPrimaryButton` all
  take their text as parameters, which is correct, but there is no shared string
  source yet (`lib/core/l10n/l10n.dart` registers no delegates). Every host has
  to hardcode the text, which is why the preview currently carries literals like
  `Log in` / `تسجيل الدخول`.
- Ask: add a shared ARB pair with `logIn`, `send`, `attach`, `inputHint`, `help`
  and expose `context.sharedL10n` so feature screens and `lib/shared` demos read
  the same strings. Generate with `tool/gen_l10n.sh`.


### Proposal: put the cross-drive Kotlin workaround in the repo

- File: `android/gradle.properties`
- Why: on Windows, when the project is not on the same drive as the pub cache,
  `:shared_preferences_android:compileDebugKotlin` fails with
  `IllegalArgumentException: this and base files have different roots`.
  Currently worked around only on this machine via
  `~/.gradle/gradle.properties`, so every other dev/CI on Windows hits it.

```diff
 org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
 android.useAndroidX=true
+# Different drive than the pub cache -> Kotlin incremental cache cannot
+# relativize source paths. See AGENTS.md task file for details.
+kotlin.incremental=false
```

## Observed issues (not fixed)

- `android/`: Kotlin `2.4.10` is flagged as soon-to-be-unsupported by the Flutter
  tool; needs `2.4.20+` in `android/settings.gradle`.
- `lib/core/l10n/l10n.dart` has an empty delegate list, so no feature strings are
  registered yet; the shared widgets therefore take all text as parameters.
- `lib/app.dart` still ships the Flutter counter template as its home screen.
- **Keyboard covers a bottom-bar host:** `Scaffold.bottomNavigationBar` is pinned
  to the bottom of the screen, so anything passed there (composer, nav bar) is
  hidden by the on-screen keyboard. `AppChatInputBar` must be hosted in
  `Scaffold.body`; the chat feature should follow this when it builds the real
  screen.

## Progress log

- 2026-12-15: fixed `AppBottomNav` import, added `AppHeader`; tests green.
- 2026-12-15: blue `AppTheme` added then reverted on request.
- 2026-12-15: added `AppChatInputBar` (mockup pill, inner input border removed).
- 2026-12-15: composer moved from `bottomNavigationBar` into the body so the
  keyboard no longer hides it.
- 2026-12-16: send button disabled until the field holds a non-whitespace
  character; optional `canSend` override for streaming states.
- 2026-12-16: added `AppPrimaryButton` (blue-to-violet gradient, stadium shape).
  RTL: gradient stops are resolved to plain alignments because a `BoxDecoration`
  paints gradients with a null text direction; the arrow is left to `Icon`'s
  `matchTextDirection` (adding a manual flip cancels the framework mirror).
- 2026-12-16: added `AppTextField` (filled, rounded, leading icon, focus/error
  borders) and stacked it above the button in the preview.
- 2026-12-16: added `AppNotificationCard` (outlined rounded card, relative
  timestamp, optional leading icon and pill action).
