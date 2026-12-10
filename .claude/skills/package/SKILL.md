---
name: package
description: Add a new local package under packages/<name> (Dart, Flutter or FFI) and wire it into the app. Use when asked to create/add a new package.
---

# Add a new package

Argument: `<name>` — package name in `snake_case` (Dart package names cannot contain `-`).

## Before creating

- Create a package only for code that must stay apart from the app: native/platform code (FFI, build hooks) or code with its own toolchain. Otherwise put it in `lib/core/`, `lib/shared/` or a feature.
- New Windows API functions belong in the existing `leaneo_windows` package: use `/native` instead.
- `packages` **must not** import the app.

## Steps

1. Create it with the matching template from the repo root:
   - Pure Dart: `dart create -t package packages/<name>`
   - Flutter widgets: `flutter create --template=package packages/<name>`
   - Native via FFI: `flutter create --template=package_ffi packages/<name>` (see `packages/leaneo_windows` for the .NET + build hook setup)
2. Clean the template: remove `example/`, sample code, `LICENSE` and `CHANGELOG.md`; in `pubspec.yaml` set `description`, `version: 0.1.0`, `publish_to: none`.
3. `analysis_options.yaml`: keep `include: package:flutter_lints/flutter.yaml` (or `lints` for pure Dart) and add

   ```yaml
   formatter:
     page_width: 120
   ```

4. `lib/<name>.dart` is the only public entry point; put internals in `lib/src/` and export the public API from it.
5. Add it to the app: `flutter pub add '<name>:{"path":"packages/<name>"}'` at the repo root.
6. Write `packages/<name>/README.md`: purpose, layout, rules, commands (see `packages/leaneo_windows/README.md`).
7. Verify: `cd packages/<name> && dart analyze && dart test` (or `flutter test`), then `flutter analyze && flutter test` at the root.
8. Update the **Structure** section of `README.md` and the Structure section of `CLAUDE.md`.

## Notes

- The app imports only `package:<name>/<name>.dart`, never `package:<name>/src/...`.
- Tests that need Windows use `@TestOn('windows')`.
