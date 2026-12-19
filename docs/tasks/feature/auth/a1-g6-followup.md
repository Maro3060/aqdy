# Task: A1 follow-up after G6 (design system)

- **Branch:** `feature/auth/a1-g6-followup`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** The auth screens look as `docs/ui-design.md` says on top of the G6 theme: text links in
  `primary` again, no styling that duplicates the G6 theme, and a proposal for the auth header that G6
  changed in `lib/shared`.

## Scope declaration

Files I expect to create/edit (must all be inside `lib/features/auth/`, `test/features/auth/`, or this file):

- `lib/features/auth/presentation/pages/login_page.dart` (forgot-password link color)
- `lib/features/auth/presentation/widgets/auth_form_layout.dart` (`SwitchAuthLink` color, `GoogleButton`
  and `AuthCard` lean on the G6 theme)
- `test/features/auth/helpers/pump_page.dart` (pump pages under `AppTheme.light`, as the app does)
- `test/features/auth/presentation/pages/login_page_test.dart`, `sign_up_page_test.dart`

Out of scope (explicitly not touching): `lib/shared/widgets/app_header.dart` (proposal below), fonts and
`pubspec.yaml` (hh11909), gender chips (they keep the radio-mark style from the gender-chips frame;
`AppFilterChip` is a filled filter chip, a different look).

## UI reference

- Section: "Login", "Sign up and complete profile"
- Frames looked at: `docs/ui/login-light.png` (links "Forgot Password?" and "Sign up" are `primary` blue)
- Layout I will build: no layout change. Link colors back to `primary`.
- Skipped: unchanged from A1.

## Tests to write first

- [x] login: "Forgot password?" and "Sign up" links use `colorScheme.primary` (fails on develop: G6's
      `textButtonTheme` makes them `onSurface`)
- [x] sign up: "Log in" link uses `colorScheme.primary`

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Tests run under `AppTheme.light`; link color tests (failing)
- [x] 2. Links use `primary` (forgot password, `SwitchAuthLink`)
- [x] 3. `GoogleButton` and `AuthCard` drop what the G6 theme now sets
- [x] 4. Header proposal written here and in the PR description
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

### Proposal: restore the auth header in `AppHeader` (hh11909)

- File: `lib/shared/widgets/app_header.dart`
- Why: since G6 the default (auth) header shows a menu icon where the brand mark was, and the auth
  screens have no drawer, so it does nothing. The brand title shows only " AI" (`title ?? ' '` lost
  `appTitle`). `ui-design.md` "Login" item 1: "AQ logo tile + 'Aqdy AI', EN/عربي pill". The class doc
  already says "Auth header (default): brand mark, title, language switch". Also, the back arrow's tooltip
  reads `routeNotFound` ("This page does not exist."); Flutter's own back tooltip fits.
- Checked: applied in a scratch worktree, `test/shared` + `test/features/auth` pass (179), and a check
  that the auth header has no menu icon and shows "Aqdy" fails before and passes after.

```diff
--- a/lib/shared/widgets/app_header.dart
+++ b/lib/shared/widgets/app_header.dart
@@ -65,10 +65,21 @@
         Builder(
           builder: (context) => AppHeaderAction(
             icon: Icons.arrow_back,
-            tooltip: l10n.routeNotFound,
+            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
             onPressed: onBackTap,
           ),
         )
+      else if (showLanguageSwitch)
+        // Auth header: brand mark instead of the menu (no drawer there).
+        Container(
+          width: 40,
+          height: 40,
+          decoration: BoxDecoration(
+            color: colors.primary.withValues(alpha: 0.08),
+            shape: BoxShape.circle,
+          ),
+          child: Icon(brandIcon, size: 20, color: colors.primary),
+        )
       else
         Builder(
           builder: (context) => AppHeaderAction(
@@ -82,7 +93,7 @@
     final titleWidget = Expanded(
       child: Text.rich(
         TextSpan(
-          text: title ?? ' ',
+          text: title ?? '${l10n.appTitle} ',
           children: [
             if (title == null)
               TextSpan(
```

## Observed issues (not fixed)

1. G6 (hh11909): no font files are bundled, so IBM Plex Serif, Fira Sans and Tajawal do not render yet
   (noted in `docs/tasks/core/g6-design.md`).
2. G6 (hh11909): `elevatedButtonTheme` and `outlinedButtonTheme` set `minimumSize: Size(double.infinity,
   52)`. Any such button placed in a `Row` or other unbounded width will throw a layout error. The auth
   buttons sit in full-width columns, so they are fine.
3. `test/shared/widgets/app_header_test.dart` has no test for the default (auth) mode, which is how the
   regression above got through.

## Progress log

- 2026-12-19: branch and plan.
- 2026-12-19: links back to primary (e04d52b); GoogleButton and AuthCard on the G6 theme (9cb7ec9);
  header proposal written.
