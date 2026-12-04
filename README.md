# markdown_code_blocks

[![pub package](https://img.shields.io/pub/v/markdown_code_blocks.svg)](https://pub.dev/packages/markdown_code_blocks)
[![CI](https://github.com/syntax-error002/markdown_code_blocks/actions/workflows/ci.yaml/badge.svg)](https://github.com/syntax-error002/markdown_code_blocks/actions/workflows/ci.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/syntax-error002/markdown_code_blocks/blob/main/LICENSE)
[![Platform](https://img.shields.io/badge/platform-flutter%20%7C%20web%20%7C%20wasm-02569B.svg)](https://pub.dev/packages/markdown_code_blocks)

Drop-in syntax-highlighted fenced code blocks for [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus) — with light/dark themes, copy feedback, optional line numbers, horizontal scroll or wrap, and a standalone `HighlightedCode` widget.

![markdown_code_blocks interactive demo](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/demo.gif)

**[Try the Interactive Web Demo](https://syntax-error002.github.io/markdown_code_blocks/)** | **[GitHub Repository](https://github.com/syntax-error002/markdown_code_blocks)** | **[Issue Tracker](https://github.com/syntax-error002/markdown_code_blocks/issues)**

---

## Why `markdown_code_blocks`?

When Flutter discontinued `flutter_markdown`, apps migrated to `flutter_markdown_plus`. Out of the box, `flutter_markdown_plus` renders fenced code blocks (```` ```dart ... ``` ````) as plain monochrome text—no syntax colors, no language badge, no copy button, and no line numbers.

Instead of replacing your entire Markdown renderer or maintaining a fragile DIY `re_highlight` wrapper, **`markdown_code_blocks` plugs into `flutter_markdown_plus` in one line**:

| Capability | Default `flutter_markdown_plus` | With `markdown_code_blocks` |
|---|---|---|
| Syntax highlighting | Plain single color | 28 common languages (or ~190 with `allLanguages: true`) |
| Light / Dark auto-theming | Static card color | Auto-switches `github` / `github-dark` via `Theme.of(context).brightness` |
| Language label & Copy button | None | Header bar with `"Copied"` state, `onCopied` callback & 48×48 target |
| Line numbers | None | Optional non-selectable gutter aligned with code lines |
| Inline `` `code` `` | Styled inline | **Untouched** (only `<pre>` blocks are replaced) |
| Standalone use outside Markdown | Not available | `HighlightedCode(code: ..., language: ...)` |

---

## Setup & Workflow

![Setup and workflow in 4 steps](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/setup_workflow.gif)

### 1. Install

Add `flutter_markdown_plus` and `markdown_code_blocks` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_markdown_plus: ^1.0.12
  markdown_code_blocks: ^0.1.2
```

```bash
flutter pub get
```

### 2. Plug into `Markdown` or `MarkdownBody`

Pass `MarkdownCodeBlocks.builders()` to `builders:`. All fenced and indented code blocks upgrade automatically, while inline `` `code` `` spans stay untouched:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

class DocsView extends StatelessWidget {
  const DocsView({super.key, required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    return MarkdownBody(
      data: markdown,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        codeblockDecoration: const BoxDecoration(),
      ),
      builders: MarkdownCodeBlocks.builders(
        const CodeBlockConfig(
          showLineNumbers: true,
        ),
      ),
    );
  }
}
```

> **Tip:** `flutter_markdown_plus` wraps every `pre` element in `styleSheet.codeblockDecoration` (a 2 px rounded card by default). Setting `codeblockDecoration: const BoxDecoration()` lets `CodeBlockConfig.borderRadius` render with crisp corners.

### 3. Or use `HighlightedCode` Standalone (Outside Markdown)

Render highlighted code anywhere in your widget tree—settings screens, API inspectors, dev tools, or onboarding cards:

```dart
import 'package:flutter/material.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

const codeCard = HighlightedCode(
  language: 'dart',
  code: '''
Future<void> main() async {
  print('Hello from HighlightedCode!');
}''',
  config: CodeBlockConfig(
    theme: CodeBlockThemes.atomOneDark,
    showLineNumbers: true,
  ),
);
```

---

## Migrating from `flutter_markdown`

```dart
// Before (discontinued flutter_markdown)
// import 'package:flutter_markdown/flutter_markdown.dart';
// MarkdownBody(
//   data: markdown,
//   syntaxHighlighter: MyCustomHighlighter(),
// )

// After (flutter_markdown_plus + markdown_code_blocks)
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

MarkdownBody(
  data: markdown,
  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
    codeblockDecoration: const BoxDecoration(),
  ),
  builders: MarkdownCodeBlocks.builders(
    const CodeBlockConfig(showLineNumbers: true),
  ),
)
```

---

## Features

- **Drop-in `flutter_markdown_plus` builder:** `MarkdownCodeBlocks.builders(config)` hooks only `<pre>` blocks—inline `` `code` `` remains untouched.
- **Standalone `HighlightedCode` widget:** Same rendering engine, themes, copy button, and line numbers outside Markdown.
- **8 Built-in Themes + Custom Theme Maps:** Auto-picks light/dark from `Theme.of(context).brightness` when `theme` is `null`.
- **Smart Language Aliases & Safe Fallback:** Maps `js` → `javascript`, `ts` → `typescript`, `sh`/`shell`/`zsh` → `bash`, `yml` → `yaml`, `py` → `python`, `c++` → `cpp`, `cs` → `csharp`, and more. Unknown or empty languages fall back cleanly to plain monospace text and never throw.
- **Copy Feedback & Callback:** Copies exact source code via `package:flutter/services.dart` `Clipboard`, triggers `onCopied(code)`, shows `"Copied"` state for `copiedDuration`, and resets cleanly.
- **Scroll or Wrap:** Horizontal `SingleChildScrollView` with `Scrollbar` by default, or `wrapLines: true` with per-line aligned line numbers.
- **Fast on Huge Blocks:** Single cached `Highlight` instance, linear-time span renderer, and 100-line paragraph chunking (handles 5,000-line Dart blocks smoothly without jank).
- **WASM-Ready & All 6 Platforms:** Zero `dart:io`, `dart:html`, or `dart:isolate` imports. Runs on Android, iOS, Web (JS & Wasm), Windows, macOS, and Linux.
- **Accessible by Default:** `Semantics` labels, `Tooltip` on the copy button, ≥ 48×48 tap target, `MediaQuery` text scaling support, and selectable code text (`SelectionArea`) with non-selectable line numbers.

---

## Configuration (`CodeBlockConfig`)

| Option | Type | Default | Description |
|---|---|---|---|
| `showLanguageLabel` | `bool` | `true` | Displays the fence language tag in the header when present. |
| `showCopyButton` | `bool` | `true` | Displays the accessible copy button with `"Copied"` feedback. |
| `showLineNumbers` | `bool` | `false` | Renders a non-selectable 1-based line-number gutter on the left. |
| `wrapLines` | `bool` | `false` | Wraps long lines (`true`) instead of scrolling horizontally (`false`). |
| `theme` | `Map<String, TextStyle>?` | `null` | Syntax theme map. When `null`, auto-picks `github` or `githubDark` from `Theme.of(context).brightness`. |
| `textStyle` | `TextStyle?` | `null` | Base monospace `TextStyle` merged with the theme's `'root'` foreground color. |
| `padding` | `EdgeInsetsGeometry` | `EdgeInsets.all(16)` | Inner padding around the code content. |
| `borderRadius` | `BorderRadiusGeometry` | `BorderRadius.circular(8)` | Outer border radius of the code block card. |
| `copiedDuration` | `Duration` | `Duration(seconds: 2)` | Duration `"Copied"` feedback stays visible before resetting. |
| `onCopied` | `ValueChanged<String>?` | `null` | Callback invoked with the copied source string when copy is tapped. |
| `headerBuilder` | `CodeBlockHeaderBuilder?` | `null` | Overrides the default header bar with a custom widget. |
| `allLanguages` | `bool` | `false` | Registers all ~190 `re_highlight` languages instead of the default ~28 common languages. |

### Custom Header Override (`headerBuilder`)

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

### Custom Theme Map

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

---

## Theme Gallery

Pass a theme constant from `CodeBlockThemes`, look it up by name with `CodeBlockThemes.byName('monokai')`, or leave `theme: null` to follow `Theme.of(context).brightness` automatically.

![Theme gallery cycling across all 8 built-in themes](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/theme_gallery.gif)

| Light (`CodeBlockThemes.github`) | Dark (`CodeBlockThemes.githubDark`) |
|---|---|
| ![GitHub Light Theme](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/github_light.png) | ![GitHub Dark Theme](https://raw.githubusercontent.com/syntax-error002/markdown_code_blocks/main/screenshots/github_dark.png) |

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

---

## Languages & Aliases

By default (`allLanguages: false`), `markdown_code_blocks` registers a fast cached `Highlight` instance with **28 popular languages**:

`bash`, `c`, `cpp`, `csharp`, `css`, `dart`, `diff`, `dockerfile`, `go`, `ini`, `java`, `javascript`, `json`, `kotlin`, `makefile`, `markdown`, `php`, `plaintext`, `powershell`, `python`, `ruby`, `rust`, `scss`, `sql`, `swift`, `typescript`, `xml`, `yaml`.

Need Haskell, Elixir, GraphQL, Clojure, or another niche grammar? Set `allLanguages: true` in `CodeBlockConfig` to enable all ~190 languages bundled in `re_highlight`.

Common Markdown fence aliases are normalized automatically:

| Fence Tag | Resolved Language |
|---|---|
| `js`, `jsx`, `mjs`, `cjs` | `javascript` |
| `ts`, `tsx`, `mts`, `cts` | `typescript` |
| `py`, `py3`, `python3` | `python` |
| `sh`, `shell`, `zsh`, `fish`, `console` | `bash` |
| `yml` | `yaml` |
| `html`, `htm`, `svg`, `xhtml` | `xml` |
| `md`, `mkd`, `mdown` | `markdown` |
| `cs`, `c#`, `dotnet` | `csharp` |
| `c++`, `cc`, `cxx`, `hpp` | `cpp` |
| `rs` / `kt` / `rb` / `docker` | `rust` / `kotlin` / `ruby` / `dockerfile` |

---

## FAQ

**Does this affect inline `` `code` `` spans?**
No. `MarkdownCodeBlocks.builders()` only registers a builder for `<pre>` block elements, leaving inline `<code>` spans untouched.

**What happens when a fenced block has no language or an unknown language?**
It renders safely as plain monospace text without throwing, and still provides the copy button, line numbers, and theme background.

**Why didn't changing `CodeBlockConfig` at runtime update an existing `Markdown` widget?**
`flutter_markdown_plus` only re-parses when `data` or `styleSheet` changes. If your app toggles themes, line numbers, or wrap mode dynamically, pass `key: ValueKey(config)` to `Markdown` or `MarkdownBody` (and pass tear-off methods rather than inline closures to `onCopied` / `headerBuilder` so `config` equality stays stable).

**How does it handle large files (e.g., 5,000 lines)?**
`HighlightedCode` caches highlighted `TextSpan` trees across unrelated parent rebuilds, uses a linear-time `HighlightRenderer` (avoiding `re_highlight`'s quadratic list-copy bottleneck), and splits large horizontal blocks into 100-line paragraph chunks.

**Does it work on Web and WASM?**
Yes. The package never imports `dart:io`, `dart:html`, or `dart:isolate`, and uses Flutter's `Clipboard` from `package:flutter/services.dart`.

---

## Roadmap

Planned for future releases beyond `v0.1.0`:
- GitHub-style callouts (`[!NOTE]`, `[!TIP]`, `[!WARNING]`)
- Mermaid diagram block rendering
- Footnotes, localized copy labels, and line-highlighting ranges (`{1,3-5}`)
