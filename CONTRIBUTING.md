# Contributing to `markdown_code_blocks`

Thank you for your interest in contributing to `markdown_code_blocks`!

## Development Setup

1. Install the latest stable Flutter SDK (the package supports Flutter 3.35 and later).
2. Clone the repository and fetch dependencies:

```bash
flutter pub get
```

3. Run checks before opening a pull request:

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
(cd compat/material_ui_app && flutter test)
dart pub publish --dry-run
```

## Guidelines

- Import Material widgets through `lib/src/material_compat.dart` only. Apps use either `flutter/material.dart` or `material_ui`, and both must keep working.
- Follow strict Dart analysis rules (`strict-casts`, `strict-inference`, `strict-raw-types`, and `flutter_lints`).
- Keep the package WASM-ready and 6-platform compatible: never import `dart:io`, `dart:html`, or `dart:isolate`.
- Document all public APIs with dartdoc comments and runnable examples where helpful.
- Add unit, widget, and/or golden tests for any new feature or bug fix.
- Update `CHANGELOG.md` under an unreleased or versioned section when making user-facing changes.

## Releasing

Maintainers only. Publishing from GitHub Actions must be enabled once on the package's Admin tab on pub.dev, with the tag pattern `v{{version}}`.

1. Merge a pull request that sets the new `version` in `pubspec.yaml` and describes it in `CHANGELOG.md`.
2. Tag the merged commit and push the tag:

```bash
git checkout main && git pull
git tag v1.2.3
git push origin v1.2.3
```

`.github/workflows/publish.yaml` then checks the tag, runs CI, and publishes. A published version cannot be deleted.
