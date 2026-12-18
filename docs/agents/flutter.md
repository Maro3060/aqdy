# Flutter conventions and localization

Part of [`AGENTS.md`](../../AGENTS.md) (section 6 for Flutter, and section 8). Read it before you write or
change Flutter code or ARB files.

## 6. Code conventions (Flutter)

**Architecture** (per feature):

```
lib/features/<feature>/
├── data/          # datasources, models (DTOs), repository implementations
├── domain/        # entities, abstract repositories, use cases (pure Dart)
├── presentation/  # bloc|cubit/, pages/, widgets/
└── l10n/          # <feature>_en.arb, <feature>_ar.arb
```

- Dependencies point inward: `presentation` -> `domain` <- `data`.
- **Never import code from another feature.** If you need something shared, use what exists in `shared/` or `core/`; if it does not exist, propose it (section 4).
- Follow the existing error-handling pattern in `lib/core/error/`. Do not invent a new one.
- Bloc/Cubit classes depend on use cases or repositories, never on Dio, Firebase, etc. Blocs never call other Blocs.
- Add a use case only when it holds real logic or combines repositories; otherwise call the repository.

**State management:**

- **Cubit by default.** Use **Bloc** only when you need events, debounce/throttle, or event traceability.
- States are **sealed classes extending `Equatable`**, handled with exhaustive `switch`.
- Use `BlocBuilder` for UI, `BlocListener` for one-off side effects, `BlocSelector`/`buildWhen` to limit rebuilds.

**Tests:**

- Mirror `lib/` under `test/features/<feature>/`.
- Every new Bloc/Cubit and every new use case gets tests. Use the test libraries already in `pubspec.yaml` (propose additions via section 4).

**UI:**

- Build screens as [`docs/ui-design.md`](../ui-design.md) describes them (layout, data, Skip lists), with
  the frames in `docs/ui/` as the style reference (section 5, step 2).
- No hardcoded colors, text styles, or user-facing strings. Use `Theme.of(context)` and l10n.
- RTL-safe widgets: `EdgeInsetsDirectional`, `AlignmentDirectional`, `start`/`end` instead of `left`/`right`.
- Use skeleton loaders while Markdown/AI responses stream. Keep transitions smooth (60fps target).

## 8. Localization (EN/AR)

- Each feature owns `lib/features/<feature>/l10n/<feature>_en.arb` and `<feature>_ar.arb`, with its own generated class `<Feature>L10n` and a `context.<feature>L10n` extension.
- **Never** edit another feature's ARB files or the shared core set (`lib/core/l10n/`). If a string is needed in core, propose it in the PR description and a dev adds it.
- Generate **only** via `tool/gen_l10n.sh` (one `flutter gen-l10n` run per feature). Never hand-edit generated files.
- The delegate registry is generated into `l10n.dart` by that script. Do not edit `app.dart` or hand-edit the registry. If it conflicts on merge, regenerate; do not hand-resolve.
- New feature checklist: create both ARB files, run the script, add the `context.<feature>L10n` extension.
- Every key must exist in **both** EN and AR, each with an `@key` description.
