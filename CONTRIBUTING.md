# Contributing to `markdown_code_blocks`

Thank you for your interest in contributing to `markdown_code_blocks`!

## Development Setup

1. Install the latest stable Flutter SDK (`>=3.24.0`, Dart `>=3.5.0`).
2. Clone the repository and fetch dependencies:

```bash
flutter pub get
```

3. Run checks before opening a pull request:

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
dart pub publish --dry-run
```

## Guidelines

- Follow strict Dart analysis rules (`strict-casts`, `strict-inference`, `strict-raw-types`, and `flutter_lints`).
- Keep the package WASM-ready and 6-platform compatible: never import `dart:io`, `dart:html`, or `dart:isolate`.
- Document all public APIs with dartdoc comments and runnable examples where helpful.
- Add unit, widget, and/or golden tests for any new feature or bug fix.
- Update `CHANGELOG.md` under an unreleased or versioned section when making user-facing changes.
