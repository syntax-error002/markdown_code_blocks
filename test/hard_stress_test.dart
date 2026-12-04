import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/language_registry.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Hard adversarial & layout stress tests', () {
    testWidgets(
      'unbounded horizontal constraints (Row / horizontal scroll) do not crash',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    HighlightedCode(
                      code: 'void main() {\n  print("hello");\n}',
                      language: 'dart',
                      config: CodeBlockConfig(showLineNumbers: true),
                    ),
                    SizedBox(width: 16),
                    HighlightedCode(
                      code: 'def foo():\n  return 1',
                      language: 'py',
                      config: CodeBlockConfig(
                        showLineNumbers: true,
                        wrapLines: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'inside AlertDialog (IntrinsicWidth) and IntrinsicHeight does not crash',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  AlertDialog(
                    title: Text('Code'),
                    content: HighlightedCode(
                      code: 'const x = 1;\nconst y = 2;',
                      language: 'js',
                      config: CodeBlockConfig(showLineNumbers: true),
                    ),
                  ),
                  IntrinsicHeight(
                    child: HighlightedCode(
                      code: 'print(1);',
                      language: 'dart',
                      config: CodeBlockConfig(
                        showLineNumbers: true,
                        wrapLines: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('custom theme missing root color still has readable contrast', (
      tester,
    ) async {
      // Custom light background theme with NO root color in a DARK MaterialApp!
      const lightBgNoColorTheme = <String, TextStyle>{
        'root': TextStyle(backgroundColor: Color(0xFFFFFFFF)),
        'keyword': TextStyle(color: Color(0xFFD73A49)),
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: const Scaffold(
            body: HighlightedCode(
              code: 'final plainIdentifier = 1;',
              language: 'dart',
              config: CodeBlockConfig(theme: lightBgNoColorTheme),
            ),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(
        find.descendant(
          of: find.byType(SelectionArea),
          matching: find.byType(Text),
        ),
      );
      final spanStyle = textWidget.textSpan!.style!;
      // Must NOT be null (which would inherit white text on white background)
      // and must be dark text for light background.
      expect(spanStyle.color, isNotNull);
      expect(spanStyle.color!.computeLuminance(), lessThan(0.3));
    });

    testWidgets(
      'nested inside MarkdownBody(selectable: true) and outer SelectionArea',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              // ignore: deprecated_member_use
              return MaterialUiCompatibilityBridge(
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: Scaffold(
              body: SelectionArea(
                child: MarkdownBody(
                  selectable: true,
                  data: 'Paragraph with `inline`.\n\n```dart\nvoid f() {}\n```',
                  builders: MarkdownCodeBlocks.builders(
                    const CodeBlockConfig(showLineNumbers: true),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(HighlightedCode), findsOneWidget);
      },
    );

    testWidgets('fenced blocks inside blockquotes and lists render cleanly', (
      tester,
    ) async {
      const md = '''
> ```dart
> void inQuote() {}
> ```

- List item
  ```python
  def in_list():
      return 1
  ```
''';
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) {
            // ignore: deprecated_member_use
            return MaterialUiCompatibilityBridge(
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Scaffold(
            body: SingleChildScrollView(
              child: MarkdownBody(
                data: md,
                builders: MarkdownCodeBlocks.builders(
                  const CodeBlockConfig(showLineNumbers: true),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(HighlightedCode), findsNWidgets(2));
    });

    testWidgets('preserves HTML entities, generics, &&, and CRLF cleanly', (
      tester,
    ) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? copied;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      const md = '''
```dart
List<Map<String, int>> check(bool a, bool b) => a && b ? [] : <Map<String, int>>[];
```
''';
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) {
            // ignore: deprecated_member_use
            return MaterialUiCompatibilityBridge(
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Scaffold(
            body: MarkdownBody(
              data: md,
              builders: MarkdownCodeBlocks.builders(),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pump();
      expect(
        copied,
        'List<Map<String, int>> check(bool a, bool b) => a && b ? [] : <Map<String, int>>[];',
      );
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('RTL app keeps code block LTR and renders without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: HighlightedCode(
                code: 'if (a < b) {\n  return a + b;\n}',
                language: 'dart',
                config: CodeBlockConfig(showLineNumbers: true),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final bodyDir = tester.widget<Directionality>(
        find
            .descendant(
              of: find.byType(SelectionArea),
              matching: find.byType(Directionality),
            )
            .first,
      );
      expect(bodyDir.textDirection, TextDirection.ltr);
    });

    testWidgets(
      'rapid toggle of wrapLines and showLineNumbers does not crash',
      (tester) async {
        var wrap = false;
        var numbers = false;
        late StateSetter setS;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  setS = setState;
                  return HighlightedCode(
                    code: '${'a' * 500}\n${'b' * 500}',
                    language: 'dart',
                    config: CodeBlockConfig(
                      wrapLines: wrap,
                      showLineNumbers: numbers,
                    ),
                  );
                },
              ),
            ),
          ),
        );

        for (var i = 0; i < 6; i++) {
          setS(() {
            wrap = !wrap;
            numbers = i.isEven;
          });
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'dot-scoped highlight tokens fall back to parent scope in monokai',
      () {
        // Python def emits 'title.function_' in re_highlight; monokai only defines 'title'.
        const base = TextStyle(color: Color(0xFFDDDDDD), fontSize: 13.5);
        final res = highlightCode(
          code: 'def greet(name):\n    return name',
          rawLanguage: 'python',
          theme: CodeBlockThemes.monokai,
          baseStyle: base,
        );

        final colors = <Color?>{};
        res.span.visitChildren((span) {
          if (span is TextSpan && span.text == 'greet') {
            colors.add(span.style?.color);
          }
          return true;
        });
        // In monokai, 'title' is 0xffa6e22e (green), NOT fallback 0xffdddddd.
        expect(colors, contains(CodeBlockThemes.monokai['title']!.color));
      },
    );

    testWidgets('changing code resets active Copied state immediately', (
      tester,
    ) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async {
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      var snippet = 'final a = 1;';
      late StateSetter setS;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setS = setState;
                return HighlightedCode(code: snippet, language: 'dart');
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pump();
      expect(find.text('Copied'), findsOneWidget);

      setS(() => snippet = 'final b = 2;');
      await tester.pump();
      expect(find.text('Copied'), findsNothing);
    });
  });
}
