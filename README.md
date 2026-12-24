# markdown_code_blocks

[![pub package](https://img.shields.io/pub/v/markdown_code_blocks.svg)](https://pub.dev/packages/markdown_code_blocks)
[![CI](https://github.com/syntax-error002/markdown_code_blocks/actions/workflows/ci.yaml/badge.svg)](https://github.com/syntax-error002/markdown_code_blocks/actions/workflows/ci.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/syntax-error002/markdown_code_blocks/blob/main/LICENSE)

Syntax-highlighted code blocks for [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus), [`gpt_markdown`](https://pub.dev/packages/gpt_markdown), and plain Flutter. Copy button, line numbers, file names, diffs, collapsing, and light and dark themes. Built to stay smooth while an AI reply streams in.

![A simulated chat reply streaming into a highlighted code block](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/streaming.gif)

[Try the web demo](https://syntax-error002.github.io/markdown_code_blocks/)

## Quick start

```bash
flutter pub add flutter_markdown_plus markdown_code_blocks
```

Pass the builders to any `Markdown` or `MarkdownBody`:

```dart
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

MarkdownBody(
  data: markdown,
  // Removes the default card behind the block, which would show at the corners.
  styleSheet: MarkdownStyleSheet(codeblockDecoration: const BoxDecoration()),
  builders: MarkdownCodeBlocks.builders(
    const CodeBlockConfig(showLineNumbers: true),
  ),
)
```

Inline `` `code` `` is left as it is. Requires Flutter 3.35 or later.

### With gpt_markdown

```dart
GptMarkdown(
  markdown,
  codeBuilder: (context, name, code, closed) =>
      HighlightedCode.fromFence(info: name, code: code),
)
```

`HighlightedCode.fromFence` fits any Markdown package that lets you build code blocks yourself. `markdown_widget`, for example, takes it in `PreConfig(builder: ...)`.

### Without Markdown

```dart
const HighlightedCode(
  language: 'dart',
  code: "void main() => print('Hello');",
)
```

## Streaming AI replies

Append to `data` as tokens arrive. There is nothing to configure, and a code block that has no closing fence yet is fine:

```dart
stream.listen((token) => setState(() => reply += token));
```

Highlighting has to read a whole block, so repeating it for every token gets slow as the block grows. From 2,000 characters on, new text is shown right away in the plain text color and is highlighted a moment later (about 0.1 seconds, longer for very large blocks).

Median time to build a frame while adding one token per frame inside `MarkdownBody`:

| Lines already in the block | 0.1.1 | 0.2.0 |
|---|---|---|
| 50 | 10.8–11.4 ms | 4.6–4.8 ms |
| 200 | 6.9–7.0 ms | 5.4–5.6 ms |
| 600 | 13.0–13.7 ms | 7.4–7.7 ms |

Range over two or three runs, release web build in headless Chrome on a cloud machine. Expect different numbers on your devices. `MarkdownBody` itself parses the whole message again on every update, and that cost remains.

## In the fence

| Write | To get |
|---|---|
| ```` ```dart {1,3-5} ```` | Highlighted lines, counted from the top of the block |
| ```` ```dart title="lib/main.dart" ```` | A file name in the header |
| ```` ```dart:lib/main.dart ```` | The same, in the form some AI models write |
| ```` ```dart start=40 ```` | Line numbers that begin at 40 |
| ```` ```diff ```` | Green and red lines |

`HighlightedCode` has the matching parameters `highlightedLines`, `title`, and `firstLineNumber`.

## Options

| `CodeBlockConfig` | Default | |
|---|---|---|
| `showLanguageLabel` | `true` | Shows the language in the header. |
| `showCopyButton` | `true` | Shows the copy button. |
| `showLineNumbers` | `false` | Shows line numbers. They are left out of selected text. |
| `wrapLines` | `false` | Wraps long lines instead of scrolling sideways. |
| `theme` | `null` | One of the `CodeBlockThemes` or your own map. `null` follows the app's light or dark mode. |
| `textStyle` | `null` | Merged over the default monospace style. |
| `padding` | `EdgeInsets.all(16)` | Space around the code. |
| `borderRadius` | `BorderRadius.circular(8)` | Corners of the block. |
| `copiedDuration` | 2 seconds | How long "Copied" stays visible. |
| `onCopied` | `null` | Called with the copied code. |
| `collapsedLines` | `null` | Shortens longer blocks and adds a "Show more" button. Copying still copies everything. |
| `headerActions` | `null` | Adds your own buttons to the header. |
| `headerBuilder` | `null` | Replaces the header. |
| `allLanguages` | `false` | Enables all of the roughly 190 `re_highlight` languages. |
| `labels` | English | Button and screen-reader texts, for translation. |

### Extra buttons

```dart
CodeBlockConfig(
  headerActions: (context, data) => [
    IconButton(
      tooltip: 'Run',
      icon: const Icon(Icons.play_arrow),
      onPressed: () => runCode(data.code, data.language),
    ),
  ],
)
```

### Custom header

```dart
CodeBlockConfig(
  headerBuilder: (context, data) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row(
      children: [
        Text(data.language ?? 'plain'),
        const Spacer(),
        TextButton.icon(
          onPressed: data.onCopy,
          icon: Icon(data.isCopied ? Icons.check : Icons.copy, size: 16),
          label: Text(data.isCopied ? 'Copied!' : 'Copy'),
        ),
      ],
    ),
  ),
)
```

### Custom theme

Pass any `re_highlight`-compatible `Map<String, TextStyle>`:

```dart
const oceanTheme = <String, TextStyle>{
  'root': TextStyle(
    color: Color(0xFFE0FBFC),
    backgroundColor: Color(0xFF0B2545),
  ),
  'keyword': TextStyle(color: Color(0xFFEE6C4D), fontWeight: FontWeight.bold),
  'string': TextStyle(color: Color(0xFF98C1D9)),
  'comment': TextStyle(color: Color(0xFF6B8CAE), fontStyle: FontStyle.italic),
  'number': TextStyle(color: Color(0xFFF4D35E)),
  'title': TextStyle(color: Color(0xFF80FFDB)),
};

const config = CodeBlockConfig(theme: oceanTheme);
```

## Themes

| `github` | `githubDark` |
|---|---|
| ![GitHub light theme](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/github_light.png) | ![GitHub dark theme](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/github_dark.png) |

| Theme Name | Constant | Mode |
|---|---|---|
| `github` | `CodeBlockThemes.github` | Light (default for `Brightness.light`) |
| `github-dark` | `CodeBlockThemes.githubDark` | Dark (default for `Brightness.dark`) |
| `atom-one-light` | `CodeBlockThemes.atomOneLight` | Light |
| `atom-one-dark` | `CodeBlockThemes.atomOneDark` | Dark |
| `monokai` | `CodeBlockThemes.monokai` | Dark |
| `vs2015` | `CodeBlockThemes.vs2015` | Dark |
| `tokyo-night-light` | `CodeBlockThemes.tokyoNightLight` | Light |
| `tokyo-night-dark` | `CodeBlockThemes.tokyoNightDark` | Dark |

`CodeBlockThemes.byName('monokai')` looks a theme up by name.

## Languages

Enabled by default:

`bash`, `c`, `cpp`, `csharp`, `css`, `dart`, `diff`, `dockerfile`, `go`, `ini`, `java`, `javascript`, `json`, `kotlin`, `makefile`, `markdown`, `php`, `plaintext`, `powershell`, `python`, `ruby`, `rust`, `scss`, `sql`, `swift`, `typescript`, `xml`, `yaml`.

Set `allLanguages: true` for the rest. Code in an unknown language is shown as plain text. Common aliases work too:

| Fence Tag | Resolved Language |
|

## FAQ

**Which kind of app does it work in?**
Apps that use `package:flutter/material.dart`, the separate `material_ui` package, or Cupertino. Each is covered by tests. In a `material_ui` app, `flutter_markdown_plus` itself does not see your theme, so its regular text can be unreadable in dark mode. `MaterialUiCompatibilityBridge` from `material_ui` fixes that. The code blocks work with or without it.

**I changed the config but nothing happened.**
`flutter_markdown_plus` only rebuilds when `data` or `styleSheet` changes. Pass `key: ValueKey(config)` to `MarkdownBody`.

**How large can a block be?**
From 40,000 characters on, code shows as plain text first and is highlighted in a background isolate, so the UI keeps running. Web has no isolates, so there the page can pause while a very large block is highlighted. All lines are laid out, so for whole files use a code editor package or set `collapsedLines`.

**My code is not monospaced on the web.**
Flutter web has no built-in monospace font. Bundle one and set it with `textStyle: TextStyle(fontFamily: ...)`, as the [example](https://github.com/syntax-error002/markdown_code_blocks/tree/main/example) does.
