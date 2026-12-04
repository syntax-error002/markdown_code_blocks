## 0.1.2

- Migrated from deprecated `package:flutter/material.dart` to `package:material_ui/material_ui.dart` for Flutter 3.50+ and `160/160` static analysis compatibility.

## 0.1.1

- Updated `README.md` with badges, light/dark preview table, and direct raw GitHub URLs so demo, setup-workflow, and theme-gallery GIFs render directly on `pub.dev`.

## 0.1.0

- Initial release of `markdown_code_blocks`.
- Added `MarkdownCodeBlocks.builders(config)` for drop-in fenced code block rendering in `flutter_markdown_plus`.
- Added standalone `HighlightedCode` widget for syntax-highlighted code outside Markdown.
- Added `CodeBlockConfig` with language label, copy button, optional line numbers, horizontal scroll or line wrapping, custom `headerBuilder`, `copiedDuration`, `onCopied` callback, and `allLanguages` option.
- Added 6 built-in themes (`github`, `github-dark`, `atom-one-dark`, `atom-one-light`, `monokai`, `vs2015`) with automatic light/dark selection from `Theme.of(context).brightness` and support for custom theme maps.
- Added language alias normalization (e.g., `js` -> `javascript`, `ts` -> `typescript`, `sh`/`shell`/`zsh` -> `bash`, `yml` -> `yaml`, `py` -> `python`) with safe plain-text fallback for unknown languages.
- Added accessibility support: `Semantics` labels, copy tooltip, minimum 48x48 tap target, text scaling support, and selectable code text.
