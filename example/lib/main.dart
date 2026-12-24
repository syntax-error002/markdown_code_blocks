// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

import 'chat_demo.dart';

void main() {
  runApp(const ExampleApp());
}

/// Interactive demo showcasing `markdown_code_blocks` inside
/// `flutter_markdown_plus` and as a standalone `HighlightedCode` widget.
class ExampleApp extends StatefulWidget {
  /// Creates an [ExampleApp].
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  ThemeMode _themeMode = ThemeMode.light;
  String? _selectedThemeName;
  bool _showLineNumbers = true;
  bool _wrapLines = false;
  bool _showLanguageLabel = true;
  bool _showCopyButton = true;
  int _selectedTab = 0;

  Map<String, TextStyle>? get _resolvedSelectedTheme {
    if (_selectedThemeName == null) {
      return null;
    }
    if (_selectedThemeName == 'custom-ocean') {
      return _customOceanTheme;
    }
    return CodeBlockThemes.byName(_selectedThemeName!);
  }

  void _handleCopied(String code) {
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('Copied ${code.split('\n').length} line(s) to clipboard'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  CodeBlockConfig _buildConfig() {
    return CodeBlockConfig(
      showLanguageLabel: _showLanguageLabel,
      showCopyButton: _showCopyButton,
      showLineNumbers: _showLineNumbers,
      wrapLines: _wrapLines,
      theme: _resolvedSelectedTheme,
      // Flutter web has no system monospace font, so bundle one.
      textStyle: const TextStyle(fontFamily: 'RobotoMono'),
      onCopied: _handleCopied,
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _buildConfig();
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      title: 'markdown_code_blocks Demo',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: Builder(
        builder: (context) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return Scaffold(
            appBar: AppBar(
              title: const Text('markdown_code_blocks'),
              actions: <Widget>[
                IconButton(
                  tooltip: isDark
                      ? 'Switch to light mode'
                      : 'Switch to dark mode',
                  onPressed: () {
                    setState(() {
                      _themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
                    });
                  },
                  icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                ),
              ],
            ),
            body: Column(
              children: <Widget>[
                _ControlsBar(
                  selectedThemeName: _selectedThemeName,
                  showLineNumbers: _showLineNumbers,
                  wrapLines: _wrapLines,
                  showLanguageLabel: _showLanguageLabel,
                  showCopyButton: _showCopyButton,
                  onThemeChanged: (name) =>
                      setState(() => _selectedThemeName = name),
                  onLineNumbersChanged: (v) =>
                      setState(() => _showLineNumbers = v),
                  onWrapLinesChanged: (v) => setState(() => _wrapLines = v),
                  onLanguageLabelChanged: (v) =>
                      setState(() => _showLanguageLabel = v),
                  onCopyButtonChanged: (v) =>
                      setState(() => _showCopyButton = v),
                ),
                const Divider(height: 1),
                Expanded(
                  child: switch (_selectedTab) {
                    0 => ChatDemoView(config: config),
                    1 => _MarkdownDemoView(config: config),
                    _ => _StandaloneDemoView(config: config),
                  },
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _selectedTab,
              onDestinationSelected: (index) =>
                  setState(() => _selectedTab = index),
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  selectedIcon: Icon(Icons.chat_bubble),
                  label: 'AI chat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.article_outlined),
                  selectedIcon: Icon(Icons.article),
                  label: 'Markdown',
                ),
                NavigationDestination(
                  icon: Icon(Icons.code_outlined),
                  selectedIcon: Icon(Icons.code),
                  label: 'HighlightedCode',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  const _ControlsBar({
    required this.selectedThemeName,
    required this.showLineNumbers,
    required this.wrapLines,
    required this.showLanguageLabel,
    required this.showCopyButton,
    required this.onThemeChanged,
    required this.onLineNumbersChanged,
    required this.onWrapLinesChanged,
    required this.onLanguageLabelChanged,
    required this.onCopyButtonChanged,
  });

  final String? selectedThemeName;
  final bool showLineNumbers;
  final bool wrapLines;
  final bool showLanguageLabel;
  final bool showCopyButton;
  final ValueChanged<String?> onThemeChanged;
  final ValueChanged<bool> onLineNumbersChanged;
  final ValueChanged<bool> onWrapLinesChanged;
  final ValueChanged<bool> onLanguageLabelChanged;
  final ValueChanged<bool> onCopyButtonChanged;

  @override
  Widget build(BuildContext context) {
    final themeItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        value: null,
        child: Text('Auto (Brightness)'),
      ),
      for (final name in CodeBlockThemes.builtIn.keys)
        DropdownMenuItem<String?>(value: name, child: Text(name)),
      const DropdownMenuItem<String?>(
        value: 'custom-ocean',
        child: Text('custom-ocean (Map)'),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          DropdownButton<String?>(
            value: selectedThemeName,
            items: themeItems,
            onChanged: onThemeChanged,
          ),
          FilterChip(
            label: const Text('Line numbers'),
            selected: showLineNumbers,
            onSelected: onLineNumbersChanged,
          ),
          FilterChip(
            label: const Text('Wrap lines'),
            selected: wrapLines,
            onSelected: onWrapLinesChanged,
          ),
          FilterChip(
            label: const Text('Language label'),
            selected: showLanguageLabel,
            onSelected: onLanguageLabelChanged,
          ),
          FilterChip(
            label: const Text('Copy button'),
            selected: showCopyButton,
            onSelected: onCopyButtonChanged,
          ),
        ],
      ),
    );
  }
}

class _MarkdownDemoView extends StatelessWidget {
  const _MarkdownDemoView({required this.config});

  final CodeBlockConfig config;

  @override
  Widget build(BuildContext context) {
    return Markdown(
      key: ValueKey<CodeBlockConfig>(config),
      data: _sampleMarkdown,
      styleSheet: MarkdownStyleSheet(
        codeblockDecoration: const BoxDecoration(),
      ),
      builders: MarkdownCodeBlocks.builders(config),
    );
  }
}

class _StandaloneDemoView extends StatelessWidget {
  const _StandaloneDemoView({required this.config});

  final CodeBlockConfig config;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          'Standalone HighlightedCode Widget',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Use HighlightedCode outside Markdown anywhere in your widget tree.',
        ),
        const SizedBox(height: 16),
        HighlightedCode(
          language: 'dart',
          code: _standaloneDartSnippet,
          config: config,
        ),
        const SizedBox(height: 16),
        HighlightedCode(
          language: 'py',
          code: _standalonePythonSnippet,
          config: config,
        ),
        const SizedBox(height: 16),
        HighlightedCode(
          language: null,
          code:
              'Plain text block with no language specified.\nLine two keeps monospace formatting.',
          config: config,
        ),
      ],
    );
  }
}

const Map<String, TextStyle> _customOceanTheme = <String, TextStyle>{
  'root': TextStyle(
    color: Color(0xFFE0FBFC),
    backgroundColor: Color(0xFF0B2545),
  ),
  'keyword': TextStyle(color: Color(0xFFEE6C4D), fontWeight: FontWeight.bold),
  'string': TextStyle(color: Color(0xFF98C1D9)),
  'comment': TextStyle(color: Color(0xFF6B8CAE), fontStyle: FontStyle.italic),
  'number': TextStyle(color: Color(0xFFF4D35E)),
  'title': TextStyle(color: Color(0xFF80FFDB)),
  'title.function_': TextStyle(color: Color(0xFF80FFDB)),
};

const String _standaloneDartSnippet = '''
import 'package:flutter/material.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

class CodeCard extends StatelessWidget {
  const CodeCard({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    return HighlightedCode(
      language: 'dart',
      code: source,
      config: const CodeBlockConfig(showLineNumbers: true),
    );
  }
}''';

const String _standalonePythonSnippet = '''
def fibonacci(n: int) -> list[int]:
    """Generate the first n Fibonacci numbers."""
    seq = [0, 1]
    while len(seq) < n:
        seq.append(seq[-1] + seq[-2])
    return seq[:n]''';

const String _sampleMarkdown = r'''
# Markdown Code Blocks Demo

Inline code like `flutter pub add markdown_code_blocks` and `const CodeBlockConfig()` stays untouched.

## Dart (Flutter)

```dart
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

Widget buildDocs(String markdown) {
  return MarkdownBody(
    data: markdown,
    builders: MarkdownCodeBlocks.builders(
      const CodeBlockConfig(showLineNumbers: true),
    ),
  );
}
```

## TypeScript (via `ts` alias)

```ts
export async function fetchUser(id: string): Promise<{ id: string; role: 'admin' | 'member' }> {
  const response = await fetch(`/api/users/${id}`);
  if (!response.ok) {
    throw new Error(`HTTP ${response.status}: failed to fetch user profile for ${id}`);
  }
  return response.json();
}
```

## Shell (via `sh` alias)

```sh
#!/usr/bin/env bash
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

## YAML (via `yml` alias)

```yml
name: ci
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
```

## Fenced Block Without Language

```
Server started at http://localhost:8080
Press Ctrl+C to stop
```
''';
