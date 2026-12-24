## 0.2.0

- **Smoother streaming.** While text is appended to a long block, as in an AI chat reply, new text shows immediately and highlighting catches up shortly after, instead of re-highlighting the whole block for every token. No setup needed.
- **Line highlighting.** Mark lines in the fence info string (```` ```dart {1,3-5} ````) or with `HighlightedCode(highlightedLines: {1, 3})`.
- **File names.** ```` ```dart title="lib/main.dart" ````, the ```` ```dart:lib/main.dart ```` form some AI models write, or `HighlightedCode(title: ...)`. Before, the second form turned highlighting off.
- **Collapsible blocks.** `CodeBlockConfig(collapsedLines: 20)` shortens long blocks and adds a "Show more" button.
- **Diffs.** Added and removed lines in `diff` blocks have a full-width background.
- **Header actions.** `CodeBlockConfig(headerActions: ...)` adds your own buttons, such as run or save, next to the copy button.
- **Line number offset.** ```` ```dart start=40 ```` or `HighlightedCode(firstLineNumber: 40)`.
- **Other Markdown packages.** `HighlightedCode.fromFence` makes the same blocks available in `gpt_markdown` and other renderers with a code block builder.
- **Very large code** (40,000 characters or more) shows as plain text first and is highlighted in a background isolate, so it no longer blocks the UI. Web has no isolates, so there the highlighting still blocks briefly after the text appears.
- **Translatable texts.** `CodeBlockConfig(labels: CodeBlockLabels(...))` sets the button and screen-reader texts.
- **Fixed:** single characters could be missing from the shown code at syntax errors in CSS and SCSS, such as an unfinished `[`. Shown text now always matches the source.
- **Fixed:** an emoji split between two stream updates caused a rendering error.
- **Fixed:** long unbroken tokens, such as keys and encoded data, could freeze the UI for seconds.
- Faster updates of long blocks with `wrapLines` and `showLineNumbers` both on.
- An inline `theme` map that is rebuilt with equal contents no longer causes the code to be highlighted again.
- **Changed:** screen-reader labels are shorter. The block reads "Code block, dart" (was "Code block in dart"), the button "Copy code" (was "Copy code to clipboard"), and the language label is no longer announced twice. Update widget tests that look for the old labels.

## 0.1.3

- **Fixed:** 0.1.2 threw `No MaterialLocalizations found` in every app that uses `package:flutter/material.dart`. The package now works in `flutter/material.dart`, `material_ui`, Cupertino, and plain `WidgetsApp` apps, and picks the light or dark theme in each.
- **Fixed:** text selected across lines lost its line breaks when copied, in blocks with `wrapLines` and `showLineNumbers` both on and in blocks over 200 lines. The copy button was not affected.
- Lowered the minimum SDK from Flutter 3.47 to Flutter 3.35 (Dart 3.9), the oldest that the `markdown` dependency supports.
- Removed the `material_ui` dependency.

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
