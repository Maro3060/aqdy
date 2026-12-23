# UI design

How every screen looks, and which part of the design each dev builds. The source of truth for the look is
**this file and the frames in [`ui/`](ui/)** (exported from Figma on 2026-12-18). The source of truth for
**what a screen does and which data it shows** stays [`aqdy-spec.md`](../aqdy-spec.md),
[`api-contract.md`](api-contract.md) and [`analysis-schema.md`](analysis-schema.md).

Figma (reference only): https://www.figma.com/design/ie48laqG6o2zqAlOqRYOHU. The Figma file holds more than
the plan: extra screens, elements and later edits. **Anything in Figma that is not in this file or in
`ui/` is ignored.** To bring something in, add it here in a `docs/` PR first.

## Rules

0. **This file wins over the frames.** If a frame shows something this file does not list, do not build it.
   If a frame and this file disagree, follow this file. The frames show the style: colors, spacing, shapes,
   type. Each screen below lists what to skip and what changes ("Frame differences").
1. **Spec and contract win.** The design sets layout and style. Anything in a frame that the spec or contract
   does not back is **not built** (each screen below lists it under "Skip"). Want one of them? Propose it in
   a `docs/` PR first (contract changes need the devs who use them to agree, `team-plan.md`).
2. **Drawer only.** Navigation is the side drawer from the spec. Some frames show a bottom nav: ignore it.
3. **Sample data is fake.** Names, emails, prices, file names and scores in the frames are placeholders.
   Real text comes from l10n; real data from the API.
4. **Both themes, both directions.** Every screen in light and dark, English (LTR) and Arabic (RTL). Where
   a frame exists in only one theme, build the other from the tokens below. Use `start`/`end`, never
   `left`/`right` (`AGENTS.md` section 6).
5. **No hardcoded colors or text styles.** Use `Theme.of(context)`: `colorScheme`, `textTheme` and the
   theme extensions.
6. **Do not wait for G6.** Until G6 merges, build with plain Material widgets (`FilterChip`, `Chip`,
   `Card`, `SegmentedButton`) and theme colors (risk: `error` for danger, `tertiary` for caution, `primary`
   for safe). Never copy or re-create a shared widget inside your feature. After G6 merges, switch to the
   shared widgets and risk colors in a small follow-up PR.
7. **A feature never reads another feature's data.** Where a screen needs data another feature owns (for
   example the user's name), it is passed in by the composition root or the screen does without it; each
   screen below says which.

## Differences on every screen

The frames differ from each other and from the plan in the same ways on many screens. Everywhere:

1. **Inner header:** the frames use a ⋮ icon for the drawer and a scan icon at the end. Build the menu
   icon (`Icons.menu`) for the drawer and no scan icon. A share icon (settings frame) is not built either.
2. **One gradient:** the frames use several CTA gradients (blue-violet, blue-cyan, pastel). Every gradient
   CTA uses the one brand gradient (`AppBrandColors.gradient`).
3. **One language at a time:** several frames show English and Arabic side by side (labels, headings,
   buttons). Show only the current language, from l10n.
4. **No marketing claims or model names:** "Legal Engine v4.2", "99.8% Precision", "Gemini 3.1 Pro",
   "KSA Civil Code 2024", "ISO/IEC 27001", "256-Bit TLS", "Verified", "Aqdy Intelligence Engine",
   "Pro" / "AI PRO" badges next to the app name: none of them are built.
5. **Titles and labels** come from l10n with plain names ("Remind me", "Settings", "Language"), not the
   frames' marketing titles ("Contract Assistant Chat", "Legal Deadlines", "Language & Legal Syntax").
6. **Bottom nav:** ignored (rule 2).

## Tokens (G6, hh11909)

Colors sampled from the exported frames. They form a Material 3 scheme, so they map onto `ColorScheme`
slots. Names are the suggested slots; hh11909 decides the final mapping.

| Slot | Light | Dark | Used for |
|---|---|---|---|
| `surface` (page background) | `#F7F9FB` | `#0F131D` | Scaffold |
| `surfaceContainerLowest` | `#FFFFFF` | `#0A0E18` | Cards (light), deepest panels (dark) |
| `surfaceContainerLow` | `#F2F4F6` | `#171B26` | Drawer, input fills, cards (dark) |
| `surfaceContainer` | `#ECEEF0` | `#1C1F2A` | Grouped sections (settings) |
| `outlineVariant` | `#E2E8F0` | `#262A35` | Card borders, unselected chips, dividers |
| `onSurface` | `#191C1E` | `#DFE2F1` | Main text |
| `onSurfaceVariant` | `#434654` | `#C4C5D7` | Secondary text, field labels |
| `primary` | `#2250D1` | `#B6C4FF` (text) / `#6889FF` (fills) | Buttons, selected chips, links, user bubble |
| `tertiary` | `#7C2AD4` | `#D1ABFF` / `#6A05C2` | Violet accents (reminder icons) |
| `error` / `errorContainer` | `#DC2626` / `#FEF2F2` | `#FFB4AB` / `#93000A` | Danger banners, sign-out, critical flags |
| Accent cyan | `#009EC0` | `#47D6FF` | Small highlights (sign-up gradient end, badges) |

Brand gradient (CTA buttons): `AppBrandColors.gradient` (`#2B4FE8` -> `#9B2BE8`, already in code).

**Risk colors** (new theme extension, e.g. `AppRiskColors`): one color pair (foreground, container) for
`risk_level`: `safe` green, `caution` amber, `danger` red. Clause `severity` uses the same three:
`low` = safe, `medium` = caution, `high` = danger. Used by chat and history, so it lives in
`lib/core/theme`, not in a feature.

**Fonts** (owner decision; bundled as assets, all OFL, no runtime download):

| Text | English | Arabic |
|---|---|---|
| Headings (`display*`, `headline*`, `title*`, app-bar titles) | IBM Plex Serif | Tajawal |
| Body, labels, buttons, fields | Fira Sans | Tajawal |

The theme picks the family from the locale, so features never set a font.

**Shape and spacing** (read from 390-wide frames, approximate):

- Page padding 16; gap between cards 12-16.
- Cards: radius 16, 1px `outlineVariant` border, no or very soft shadow.
- Text fields: radius 12, filled `surfaceContainerLow`, leading icon, label above the field.
- Buttons: primary CTA = full-width gradient stadium, height 52 (`AppPrimaryButton`); secondary = outlined
  stadium; destructive = `errorContainer` fill with `error` text.
- Chips and pills: stadium. Filter chip selected = `primary` fill, `onPrimary` text; unselected = outlined.
- Unread dot 8px `primary`. Avatar 36px circle (initials when there is no photo).

## Shared widgets (hh11909)

Already in `lib/shared/widgets` (from the design): `AppHeader`, `AppHeaderAction`, `AppDrawer`, `AppShell`,
`AppChatInputBar`, `AppPrimaryButton`, `AppTextField`, `OutlinedCard`.

Needed by more than one feature, so G6 adds or adjusts them (features use them, never copy them):

1. **Inner-screen header** (`header.png`), used by every shell route:
   - start: menu icon (opens the drawer), or a back arrow when the route was pushed on top of another
     (subscription from settings);
   - serif title, **set by the route** (the chat shows the contract title);
   - **actions set by the route** (the chat's export-PDF button); today `AppShell` takes actions only from
     the composition root, so G6 adds a way for a route to provide its title and actions;
   - avatar: initials from `GET /v1/me`, passed in by the composition root like the drawer's profile
     footer; tap opens settings.
   - No language pill: it stays on the auth header only (language changes in settings).
2. **Drawer** to match `drawer-dark.png` (details under "Drawer" below).
3. **`AppFilterChip`**: the stadium filter chip (history, notifications).
4. **`AppStatusPill`**: small colored pill with an optional dot, fed by the risk colors (risk level,
   severity, "In 22 days").
5. **Section card**: titled card with icon used by settings and the subscription tiers (or a variant of
   `OutlinedCard`).
6. `AppBottomNav`: deleted (drawer only).
7. `ConnectionBanner`: not in the frames. A bar above every screen, only while the server cannot be reached:
   icon, "No internet connection" or "Can't reach the server", and "Retry". Error container colors.

## Screens

Each screen: frames, who builds it (task), layout top to bottom, where the data comes from, and what to skip.

### Login (MazenGomaa, A1)

Frames: [`login-light.png`](ui/login-light.png), [`login-dark.png`](ui/login-dark.png).

Layout:

1. Auth header: AQ logo tile + "Aqdy AI", EN/عربي pill.
2. Logo tile (the header already shows the app name; no tagline). The whole screen fits a 360x700
   phone with no scroll.
3. "Welcome back" (serif heading) + one-line subtitle.
4. Email field (envelope icon), password field (lock icon, eye toggle), "Forgot password?" text link at
   the end under the password (opens a small sheet: email field + "Send reset link"; Firebase
   `sendPasswordResetEmail`; same confirmation whether or not the account exists).
5. Gradient "Log in ->" button.
6. "OR CONTINUE WITH" divider, outlined "Continue with Google" button with the Google mark.
7. "Don't have an account? **Sign up**" link.

Data: Firebase Auth (email/password, Google), then `GET /v1/me`.

Skip: help (?) icon, "AI PRO" badge, "Legal Engine v4.2 / 99.8% Precision" strip, ISO/IEC 27001 card,
"Remember me" (Firebase keeps the session), "Email or Username" (email only), "Start 7-Day Free Trial" (the
link says "Sign up"), the second-language field labels (one language at a time, from l10n).

### Sign up and complete profile (MazenGomaa, A1)

Frames: [`signup-light.png`](ui/signup-light.png), [`signup-dark.png`](ui/signup-dark.png),
[`signup-dark-gender-chips.png`](ui/signup-dark-gender-chips.png).

Layout: same auth header; "Create account" heading + subtitle; one card holding Full name, then Age and
Gender side by side (gender as two chips Male / Female, from the chips frame), Email, Password (eye
toggle); gradient "Create account"; "OR CONTINUE WITH"; "Sign up with Google"; "Already have an account?
**Log in**".

The complete-profile page (after Google sign-up, no frame) reuses the same card with Full name, Age and
Gender only.

Data: Firebase sign-up, then `PUT /v1/me` with `full_name`, `gender`, `age` (13-120).

Skip: help (?) icon, "PRO" badge, "Legal Engine" pill, password strength bar, terms checkbox, ISO
footer.

Frame differences: the light frame's gender dropdown is replaced by the Male / Female chips; "Security
password" is labeled "Password"; the field labels and buttons in two languages show one language.

### Chat (Maro3060, F1-F4)

Frames: [`chat-light-with-drawer.png`](ui/chat-light-with-drawer.png), [`chat-dark.png`](ui/chat-dark.png),
[`chat-ar-light-with-drawer.png`](ui/chat-ar-light-with-drawer.png) (RTL reference).

Layout:

1. Inner header: menu, title = contract title when a chat is open (else "Aqdy"), export-PDF action once an
   analysis exists (F4), avatar.
2. **Empty state** (F1): "Hello." in gradient text (spec: "Gemini-style"; no user name, the chat feature
   does not read the profile), one-line subtitle, horizontal row of suggestion chips (outlined stadium;
   spec examples). Tapping a chip puts its text in the input bar. The frames show the greeting above a
   conversation; build it only while the chat has no messages.
3. **User message**: file card(s) above a `primary` bubble with the text, aligned to the end side. Files
   picked in this session show icon, file name and size. A reopened chat only has `file_count`
   (`GET /v1/chats/{chat_id}`: names are not kept), so it shows one card "N files" instead.
   Every message has a small meta row above it: "You · 10:42" for the user, "Aqdy · Just now" for answers
   (`created_at`).
4. **AI answer** (F2), one card per analysis, from `analysis-schema.md`:
   - Banner on top colored by `risk_level` (`safe` / `caution` / `danger`), with an icon and the localized
     level name only (the frame's sentence under it is not built: the summary follows below).
   - Two stat tiles: **Risk level** (pill) and **Balance** (`party_balance.favors` -> "Balanced" or the
     favored party's `role`, with `party_balance.reason` below). These replace the frame's "Fairness score
     48/100" tile, which has no schema field.
   - "Summary" (the frame's "Comprehensive verdict") + `summary`; parties list (`role` + `description`,
     not in the frames: plain rows in the same card).
   - "Flagged clauses" + a count pill (the frame's "2 Critical Flags") + one clause card per
     `flagged_clauses` item: severity pill where the frame has the "Clause 14.2" pill, `title`, `quote`
     in the red "current text" box, `issue` text under it (not in the frames), `suggestion` in the blue
     "suggested" box, `category` tag where the frame has "@Clause 14.2", "Copy suggestion" button. Every
     card shows both boxes (one frame card has only the blue box).
   - Key dates list (`label`, `date`, `kind`; not in the frames: plain rows in the same card).
   - `explanation_md` in the Markdown viewer.
   - Action row: Export PDF (F4). It moves to the header once G6 lets the route set header actions.
   - One-line disclaimer under the card (static l10n text: AI review, not legal advice).
   - While streaming: skeleton blocks in the same shapes (`analysis-schema.md`, "Streaming order").
5. Follow-up answers (F3): plain Markdown bubbles.
6. Floating input bar: `AppChatInputBar` (attach, multi-line text, round send). Attach accepts JPG, PNG,
   HEIC, PDF only.

Skip: model chips ("Gemini Legal 2.5 Flash", "KSA Civil Code 2024"), "OCR parsed - 28 clauses", fairness
score /100, "Critical" level (use `high` severity), clause numbers, the clause card's top-end icon,
"Aqdy Legal Intelligence" sender name and "Verified" badge (the meta row says "Aqdy"), the frames' disclaimer
wording (use the l10n disclaimer), "Standard practice" line, Arabic reference row,
benchmark footnote, "Re-audit" and "Copy counter" actions, mic button (`onMic` unset).

### Drawer (hh11909 shell, G6; nesmaelsayed393 history part, H2)

Frames: [`drawer-dark.png`](ui/drawer-dark.png) (the layout to follow),
[`drawer-dark-variant.png`](ui/drawer-dark-variant.png); light in the `*-with-drawer` frames. The status
line under each history item is drawn in
[`subscription-light-with-drawer.png`](ui/subscription-light-with-drawer.png). The drawer frames differ from
each other (filled or outlined button, "New Contract", email or plan in the footer): follow the list
below.

Layout:

1. "Aqdy AI" + close X.
2. "New chat" button, outlined stadium with a plus icon.
3. Nav items with icons: Notifications, Remind me. The item of the current screen is highlighted
   (`primary` tint), as in the frames.
4. **History slot (H2):** "Recent analyses" label; search field (spec; not in the frames: use `AppTextField`
   with a search icon); filter chips row (`AppFilterChip`): Safe, Caution, Danger (multi-select, `risk`), a
   "Type" chip that opens a list of contract types (`type`), a "Date" chip that opens a date-range picker
   (`from`, `to`); list items: `title`, relative `updated_at`, a status line with a dot colored by `risk_level`
   ("Danger" / "Caution" / "Safe"; grey "No result yet" while null, which covers both running and failed). Tap
   opens the chat. Long-press or swipe: delete (`DELETE /v1/chats/{chat_id}`, confirm first).
5. Profile footer (S1, hh11909): avatar, `full_name` bold, plan below ("Standard" / "Pro"; the frames'
   email is not shown), gear -> settings.

Data: `GET /v1/chats` (`q`, `risk`, `type`, `from`, `to`); profile from `GET /v1/me`.

Skip: Arabic subtitle under "Aqdy AI", the "Filter" button (replaced by the chips row), "AI Contract Chat"
and "Subscription" nav items (subscription is reached from settings), unread badge
(needs notifications data in the shared drawer; propose later), the drawer's "Sign out" (sign out lives in
settings).

### Notifications (nesmaelsayed393, N3)

Frames: [`notifications-light.png`](ui/notifications-light.png),
[`notifications-dark.png`](ui/notifications-dark.png).

Layout:

1. Inner header: menu, "Notifications", avatar.
2. "Mark all read" text button at the end (`POST /v1/notifications/read-all`).
3. Filter chips: All / Analyses / Reminders (client-side, by `type`; no counts, the list is paged).
4. Group labels by day ("Today", "Earlier").
5. Card per item: start border colored by type (`analysis_done` primary, `analysis_failed` error,
   `reminder_due` tertiary), type icon, a title line from `type` ("Analysis ready", "Analysis failed",
   "Reminder"), unread dot, relative `created_at`, and one body line from l10n with the contract or reminder
   `title` ("Your review of "{title}" is ready."; `analysis_failed` has no title: generic text). Tap: mark
   read, open the chat (`chat_id`).

Data: `GET /v1/notifications`, `POST .../read`, `POST .../read-all`.

Skip: the "Notifications & Alerts" heading and its dot (the header has the title), in-page push banner card
(the local notification shows pushes), a fourth "Sys..." filter chip, the frames' card titles and long
body texts ("PDF Export Ready", "Deep Scan Completed": there is no such type), tag pills ("Analysis",
"2 Flagged"), per-card action buttons ("Download PDF", "View contract", "Inspect flags", "Share memo": tap
opens the chat), "Live Push Dispatch" card, bottom nav.

### Remind me (8asmalaHesham, R3)

Frames: [`reminders-light-with-drawer.png`](ui/reminders-light-with-drawer.png),
[`reminders-dark.png`](ui/reminders-dark.png), modal:
[`reminder-modal-dark.png`](ui/reminder-modal-dark.png).

Layout:

1. Inner header: menu, "Remind me", avatar.
2. Two tabs: Upcoming / Past (the frame's Upcoming / Completed / Expired map to `status=upcoming|past`;
   no counts, the list is paged).
3. Card per reminder: time pill (`AppStatusPill`: "In 22 days" when upcoming, "Sent" when past), `name`
   (serif), kebab menu (Edit, Delete), linked-contract box (`chat_title`, tap opens the chat),
   date-time row (`remind_at` in local time).
4. Gradient floating "+ Create reminder" button at the bottom end.

Modal (create and edit): title + close; Reminder name; Select contract (dropdown from `GET /v1/chats`);
suggestions row (chips from the chosen contract's `key_dates`, prefill name and date; spec, not in the
frame); Date and time; gradient "Create reminder" ("Save" when editing); "Cancel".

Data: `/v1/reminders` (`GET`, `POST`, `PATCH`, `DELETE`). The contract list and its key dates come from
the API through the reminders feature's own data source (never by importing history or chat code):
`GET /v1/chats` for the dropdown, then `GET /v1/chats/{chat_id}` (latest `analysis_id`) and
`GET /v1/analyses/{analysis_id}` for `key_dates`.

Skip: the "Legal Deadlines" heading block ("3 Active", subtitle, bell button), the third tab "Expired",
priority/type pills ("High priority", "Payment", "General"), info note, done and snooze buttons, "Aqdy AI
Sentinel" tip card; in the modal: the subtitle under the title, repeat frequency, custom alert note.

Frame differences: the modal's date and time are two fields side by side (date picker, time picker), as in
the frame; the "Linked contract" box shows the contract title, not a file name.

### Settings (hh11909, S1)

Frames: [`settings-light.png`](ui/settings-light.png), [`settings-dark.png`](ui/settings-dark.png), modal:
[`payment-modal-dark.png`](ui/payment-modal-dark.png).

Layout (grouped section cards):

1. Inner header (menu, "Settings", avatar).
2. Profile card: avatar, name, email, switch-account icon (account switcher).
3. Appearance: segmented System / Light / Dark (the app starts on System today).
4. Language: English / العربية.
5. Plan card: plan name + status pill, usage bars for scans and exports (`usage.scans` /
   `scans_limit`, `usage.exports` / `exports_limit`; "Unlimited" when null), "Manage plan" -> subscription.
6. Billing: "Add payment method" row -> modal.
7. Delete account (destructive outlined; spec + `DELETE /v1/me`; not in the frame).
8. "Sign out" (destructive fill), version footer.

Payment modal (stub, nothing is sent): title + close; two wallet buttons **PayPal** and **Google Pay**
(the frame's Apple Pay is replaced, spec); "or pay with card"; Cardholder name, Card number, Expiry, CVV;
Cancel / Save.

Data: `GET` / `PUT` / `DELETE /v1/me`. Sign out = Firebase sign-out; removing the device's FCM token
(`DELETE /v1/devices/{token}`) is part of G5's FCM token handling, not of this screen.

Skip: back arrow and share icon in the header (settings is a drawer screen: menu header), model chip in the
profile card, "Light mode active" caption, price and renewal date, "Mada / GCC" tag, saved-card list
(VISA ****), "Privacy & document vault" auto-delete toggle (uploads are never stored); in the modal: the
subtitle, "VISA · MC · MADA" label, CVV help icon, "Save for future billing" toggle, encryption footnote.

Frame differences: the plan card has two usage bars (scans, exports) instead of one "Monthly clause audit
quota" bar; the add row reads "Add payment method"; the modal's main button reads "Save"; the version footer
shows only the app version.

### Subscription (hh11909, S2)

Frames: [`subscription-light-with-drawer.png`](ui/subscription-light-with-drawer.png),
[`subscription-dark.png`](ui/subscription-dark.png).

Layout: inner header (back arrow, "Subscription", avatar); hero card (sparkle icon, serif title,
subtitle); Pro tier card (highlighted, "Most popular" badge, feature rows with checks from the spec's Pro
list); Standard tier card (feature rows from the spec's Standard list). The current plan's card shows a
"Current plan" label; the other card has the CTA: gradient "Upgrade to Pro" or outlined "Switch to
Standard", both `PUT /v1/me/plan`.

Skip: "Aqdy Intelligence Engine" pill, monthly / annual toggle and its note, prices ("$13.25", "$0 /
forever"; none in the spec, payments stubbed), plan taglines, the frames' feature rows (use the spec's
lists only), free trial and its note, trust tiles, FAQ, ISO footnote.

Frame differences: the frame's header (⋮, "Subscription Plans") becomes a back-arrow header, because
subscription is opened from settings.

## Other frames

- [`header.png`](ui/header.png): the inner-screen header component (style only; see "Differences on every
  screen", item 1, for its icons).
- [`logo.png`](ui/logo.png): the AQ logo (512 px). App icon and splash are not part of v1 docs.
