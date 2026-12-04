import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapApp(
  Widget child, {
  Brightness brightness = Brightness.light,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    theme: ThemeData(brightness: brightness),
    builder: (context, appChild) {
      // ignore: deprecated_member_use
      return MaterialUiCompatibilityBridge(
        child: appChild ?? const SizedBox.shrink(),
      );
    },
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

List<TextSpan> _collectLeafSpans(InlineSpan span) {
  final leaves = <TextSpan>[];
  span.visitChildren((child) {
    if (child is TextSpan &&
        (child.children == null || child.children!.isEmpty)) {
      leaves.add(child);
    }
    return true;
  });
  return leaves;
}

void main() {
  group('MarkdownCodeBlocks integration with flutter_markdown_plus', () {
    testWidgets('fenced block with language renders highlighted spans',
        (tester) async {
      const md = '''
```dart
void main() {
  final x = 42;
  print('hi');
}
```
''';
      await tester.pumpWidget(
        _wrapApp(
          MarkdownBody(
            data: md,
            builders: MarkdownCodeBlocks.builders(),
          ),
        ),
      );

      expect(find.byType(HighlightedCode), findsOneWidget);
      expect(find.text('dart'), findsOneWidget);

      final richFinder = find.descendant(
        of: find.byType(SelectionArea),
        matching: find.byType(Text),
      );
      expect(richFinder, findsOneWidget);
      final textWidget = tester.widget<Text>(richFinder);
      final span = textWidget.textSpan!;
      expect(span.toPlainText(), contains("void main()"));

      // Verify syntax highlighting produced multiple colors in leaf spans.
      final leaves = _collectLeafSpans(span);
      final distinctColors = leaves.map((s) => s.style?.color).toSet();
      expect(distinctColors.length, greaterThan(1));
    });

    testWidgets('fenced block without language renders cleanly',
        (tester) async {
      const md = '''
```
plain text line 1
plain text line 2
```
''';
      await tester.pumpWidget(
        _wrapApp(
          MarkdownBody(
            data: md,
            builders: MarkdownCodeBlocks.builders(),
          ),
        ),
      );

      expect(find.byType(HighlightedCode), findsOneWidget);
      expect(find.textContaining('plain text line 1'), findsOneWidget);
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
    });

    testWidgets('inline code stays untouched by MarkdownCodeBlocks',
        (tester) async {
      const md = 'Use `flutter pub get` and `dart format .` in your terminal.';
      await tester.pumpWidget(
        _wrapApp(
          MarkdownBody(
            data: md,
            builders: MarkdownCodeBlocks.builders(),
          ),
        ),
      );

      expect(find.byType(HighlightedCode), findsNothing);
      expect(find.textContaining('flutter pub get'), findsOneWidget);
    });
  });

  group('Copy button and clipboard feedback', () {
    testWidgets('copies exact code, fires callback, shows Copied, then resets',
        (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? clipboardText;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<Object?, Object?>;
          clipboardText = args['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      String? callbackCode;
      const sample = "final greeting = 'hello';";

      await tester.pumpWidget(
        _wrapApp(
          HighlightedCode(
            code: sample,
            language: 'dart',
            config: CodeBlockConfig(
              copiedDuration: const Duration(seconds: 2),
              onCopied: (value) => callbackCode = value,
            ),
          ),
        ),
      );

      expect(find.text('Copied'), findsNothing);
      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pump();

      expect(clipboardText, sample);
      expect(callbackCode, sample);
      expect(find.text('Copied'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Advance past copiedDuration -> resets back to Copy icon.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Copied'), findsNothing);
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
    });
  });

  group('Line numbers, wrap vs scroll, and headers', () {
    testWidgets('toggles line numbers on and off', (tester) async {
      const code = 'line A\nline B\nline C';

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: code,
            language: 'txt',
            config: CodeBlockConfig(showLineNumbers: true),
          ),
        ),
      );

      expect(find.text('1\n2\n3'), findsOneWidget);

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: code,
            language: 'txt',
            config: CodeBlockConfig(showLineNumbers: false),
          ),
        ),
      );

      expect(find.text('1\n2\n3'), findsNothing);
    });

    testWidgets('switches between horizontal scroll and wrapped lines',
        (tester) async {
      const code = 'final value = "a long line of dart code";\nfinal two = 2;';

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: code,
            language: 'dart',
            config: CodeBlockConfig(wrapLines: false, showLineNumbers: true),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(HighlightedCode),
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: code,
            language: 'dart',
            config: CodeBlockConfig(wrapLines: true, showLineNumbers: true),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(HighlightedCode),
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsNothing,
      );
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('supports custom headerBuilder and hiding default header',
        (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          HighlightedCode(
            code: 'echo hi',
            language: 'sh',
            config: CodeBlockConfig(
              headerBuilder: (context, data) => Text('CUSTOM:${data.language}'),
            ),
          ),
        ),
      );

      expect(find.text('CUSTOM:sh'), findsOneWidget);

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: 'echo hi',
            language: 'sh',
            config: CodeBlockConfig(
              showLanguageLabel: false,
              showCopyButton: false,
            ),
          ),
        ),
      );

      expect(find.text('sh'), findsNothing);
      expect(find.byIcon(Icons.copy_rounded), findsNothing);
    });
  });

  group('Themes and brightness', () {
    testWidgets('auto-selects light and dark themes from Theme.of(context)',
        (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(code: 'int a = 1;', language: 'dart'),
          brightness: Brightness.light,
        ),
      );

      var decorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(HighlightedCode),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      var boxDec = decorated.decoration as BoxDecoration;
      expect(boxDec.color, CodeBlockThemes.github['root']?.backgroundColor);

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(code: 'int a = 1;', language: 'dart'),
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();

      decorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(HighlightedCode),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      boxDec = decorated.decoration as BoxDecoration;
      expect(boxDec.color, CodeBlockThemes.githubDark['root']?.backgroundColor);
    });

    testWidgets('applies custom theme map', (tester) async {
      const customTheme = <String, TextStyle>{
        'root': TextStyle(
          color: Color(0xFFFAF0CA),
          backgroundColor: Color(0xFF0D3B66),
        ),
        'keyword': TextStyle(color: Color(0xFFF95738)),
      };

      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(
            code: 'void test() {}',
            language: 'dart',
            config: CodeBlockConfig(theme: customTheme),
          ),
        ),
      );

      final decorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(HighlightedCode),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final boxDec = decorated.decoration as BoxDecoration;
      expect(boxDec.color, const Color(0xFF0D3B66));
    });
  });

  group('Accessibility and edge cases', () {
    testWidgets('copy button meets 48x48 tap target, has Tooltip and Semantics',
        (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const HighlightedCode(code: 'print(1);', language: 'dart'),
        ),
      );

      final inkWellFinder = find.descendant(
        of: find.byType(HighlightedCode),
        matching: find.byType(InkWell),
      );
      expect(inkWellFinder, findsOneWidget);
      final size = tester.getSize(inkWellFinder);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      expect(find.byType(Tooltip), findsOneWidget);
      expect(find.byType(SelectionArea), findsOneWidget);
      expect(find.bySemanticsLabel('Code block in dart'), findsOneWidget);
      expect(find.bySemanticsLabel('Code language: dart'), findsOneWidget);
      expect(find.bySemanticsLabel('Copy code to clipboard'), findsOneWidget);
    });

    testWidgets('large text scale on narrow viewport does not overflow',
        (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const SizedBox(
            width: 280,
            child: HighlightedCode(
              code: 'const veryLongVariableNameForTesting = 123456;',
              language: 'javascript',
              config: CodeBlockConfig(
                showLineNumbers: true,
                wrapLines: true,
              ),
            ),
          ),
          textScaler: const TextScaler.linear(3.0),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('empty code block and very long line render cleanly',
        (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          Column(
            children: <Widget>[
              MarkdownBody(
                data: '```\n```',
                builders: MarkdownCodeBlocks.builders(),
              ),
              HighlightedCode(
                code: 'x' * 2000,
                language: 'python',
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(HighlightedCode), findsNWidgets(2));
    });

    testWidgets('unrelated parent rebuilds preserve widget state cleanly',
        (tester) async {
      var counter = 0;
      await tester.pumpWidget(
        _wrapApp(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () => setState(() => counter++),
                    child: Text('Count: $counter'),
                  ),
                  const HighlightedCode(
                    code: 'final a = 1;',
                    language: 'dart',
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Count: 0'));
      await tester.pump();
      expect(find.text('Count: 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Performance benchmark', () {
    testWidgets('renders 5,000-line Dart code block smoothly', (tester) async {
      final swHighlight = Stopwatch()..start();
      final b = StringBuffer();
      for (var i = 0; i < 5000; i++) {
        b.writeln('final int line$i = $i * 2; // comment $i');
      }
      final code5k = b.toString();
      await tester.pumpWidget(
        _wrapApp(
          HighlightedCode(
            code: code5k,
            language: 'dart',
            config: const CodeBlockConfig(showLineNumbers: true),
          ),
        ),
      );
      swHighlight.stop();

      expect(tester.takeException(), isNull);
      expect(swHighlight.elapsedMilliseconds, lessThan(5000));

      // Verify an unrelated rebuild is fast (cached highlight & chunks).
      var tick = 0;
      late StateSetter outerSetState;
      await tester.pumpWidget(
        _wrapApp(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return Column(
                children: <Widget>[
                  Text('tick:$tick'),
                  HighlightedCode(
                    code: code5k,
                    language: 'dart',
                    config: const CodeBlockConfig(showLineNumbers: true),
                  ),
                ],
              );
            },
          ),
        ),
      );

      final swRebuild = Stopwatch()..start();
      outerSetState(() => tick++);
      await tester.pump();
      swRebuild.stop();
      expect(find.text('tick:1'), findsOneWidget);
      expect(swRebuild.elapsedMilliseconds, lessThan(1000));
    });
  });
}
