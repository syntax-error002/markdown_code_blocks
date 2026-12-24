// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/fence_info.dart';
import 'package:markdown_code_blocks/src/line_utils.dart';

Widget _app(Widget body, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: brightness),
      home: Scaffold(body: body),
    );

String _lines(int count) =>
    List<String>.generate(count, (i) => 'line ${i + 1}').join('\n');

void main() {
  test('parses fence info', () {
    void check(
      String info, {
      String? language,
      String? title,
      int start = 1,
      Set<int> lines = const <int>{},
    }) {
      final fence = FenceInfo.parse(info, lineCount: 9);
      expect(fence.language, language, reason: info);
      expect(fence.title, title, reason: info);
      expect(fence.firstLineNumber, start, reason: info);
      expect(fence.highlightedLines, lines, reason: info);
    }

    check('');
    check('dart', language: 'dart');
    check('c++', language: 'c++');
    check('dart:lib/a.dart', language: 'dart', title: 'lib/a.dart');
    check('dart:', language: 'dart');
    check('dart title="my file.dart"', language: 'dart', title: 'my file.dart');
    check(
      "dart title='a.dart' {2}",
      language: 'dart',
      title: 'a.dart',
      lines: {2},
    );
    check('dart title=a.dart', language: 'dart', title: 'a.dart');
    check('dart title="{1}"', language: 'dart', title: '{1}');
    check('dart title=""', language: 'dart');
    check('title="a.txt"', title: 'a.txt');
    check('dart subtitle="x"', language: 'dart');
    check('dart{1} start=40', language: 'dart', start: 40, lines: {1});
    check('dart start=-4', language: 'dart');
    check('dart start=99999999999999999999', language: 'dart');
    check('dart restart=4', language: 'dart');
  });

  test('tells added, removed, and header lines of a diff apart', () {
    final diff = classifyDiffLines(<String>[
      '--- a/q.sql',
      '+++ b/q.sql',
      '@@ -1,3 +1,3 @@',
      ' select 1;',
      '--- old comment',
      '-- another',
      '+',
    ]);
    expect(diff.added, <int>{7});
    expect(diff.removed, <int>{5, 6});
  });

  testWidgets('Markdown fences reach the widget', (tester) async {
    await tester.pumpWidget(
      _app(
        MarkdownBody(
          data:
              '```dart {2} title="a & <b>.dart" start=40\na();\nb();\n```\n\n'
              '```ts:src/app.ts\nlet a;\n```',
          builders: MarkdownCodeBlocks.builders(
            const CodeBlockConfig(showLineNumbers: true),
          ),
        ),
      ),
    );
    final blocks = tester
        .widgetList<HighlightedCode>(find.byType(HighlightedCode))
        .toList();
    expect(blocks[0].title, 'a & <b>.dart');
    expect(blocks[0].highlightedLines, <int>{2});
    expect(find.text('40\n41'), findsOneWidget);
    expect(find.text('a & <b>.dart'), findsOneWidget);
    expect(blocks[1].language, 'ts');
    expect(find.text('src/app.ts'), findsOneWidget);
    expect(find.bySemanticsLabel('Code block, src/app.ts, ts'), findsOneWidget);
  });

  group('collapsedLines', () {
    for (final wrap in <bool>[false, true]) {
      for (final numbers in <bool>[false, true]) {
        testWidgets('wrap $wrap, numbers $numbers', (tester) async {
          await tester.pumpWidget(
            _app(
              SingleChildScrollView(
                child: HighlightedCode(
                  code: _lines(120),
                  language: 'dart',
                  config: CodeBlockConfig(
                    collapsedLines: 5,
                    wrapLines: wrap,
                    showLineNumbers: numbers,
                  ),
                ),
              ),
            ),
          );
          Finder text(String s) => find.textContaining(s, findRichText: true);
          double height() =>
              tester.getSize(find.byType(HighlightedCode)).height;

          final collapsed = height();
          expect(text('line 5'), findsOneWidget);
          expect(text('line 6'), findsNothing);

          await tester.tap(find.text('Show more'));
          await tester.pump();
          expect(text('line 120'), findsOneWidget);
          expect(height(), greaterThan(collapsed * 5));

          await tester.ensureVisible(find.text('Show less'));
          await tester.tap(find.text('Show less'));
          await tester.pumpAndSettle();
          expect(height(), collapsed);
          expect(
            tester.getTopLeft(find.byType(HighlightedCode)).dy,
            0,
            reason: 'the block is scrolled back into view',
          );
        });
      }
    }

    testWidgets('copies everything and leaves short blocks alone', (
      tester,
    ) async {
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      const config = CodeBlockConfig(collapsedLines: 5);
      await tester.pumpWidget(
        _app(HighlightedCode(code: _lines(6), config: config)),
      );
      await tester.tap(find.byTooltip('Copy code'));
      await tester.pump(const Duration(seconds: 3));
      expect(clipboard, _lines(6));

      await tester.pumpWidget(
        _app(HighlightedCode(code: _lines(5), config: config)),
      );
      expect(find.text('Show more'), findsNothing);
    });
  });

  testWidgets('header actions get the code and fit narrow blocks', (
    tester,
  ) async {
    String? ran;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 200,
          child: HighlightedCode(
            code: 'x',
            title: 'a/very/long/path/that/does/not/fit.dart',
            config: CodeBlockConfig(
              headerActions: (context, data) => <Widget>[
                IconButton(
                  tooltip: 'Run',
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () => ran = data.code,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Run'));
    expect(ran, 'x');
    expect(tester.takeException(), isNull);
  });

  testWidgets('very large code shows at once and is highlighted later', (
    tester,
  ) async {
    final code = List<String>.filled(3000, 'final a = "b"; // c').join('\n');
    Future<void> pump(String code) => tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: HighlightedCode(
            code: code,
            language: 'dart',
            // A new but equal map each time, as with an inline theme.
            config: CodeBlockConfig(theme: Map.of(CodeBlockThemes.github)),
          ),
        ),
      ),
    );
    bool highlighted() {
      final keyword = CodeBlockThemes.github['keyword']!.color;
      var found = false;
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        text.textSpan?.visitChildren((span) {
          found |= span.style?.color == keyword;
          return !found;
        });
      }
      return found;
    }

    await pump(code);
    expect(find.textContaining('final a'), findsWidgets);
    expect(highlighted(), isFalse);

    await tester.pump(const Duration(milliseconds: 1));
    await pump('$code\nfinal z = 1;');
    for (var i = 0; i < 100 && !highlighted(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(highlighted(), isTrue);

    // Disposing while a pass is running or scheduled must be safe.
    await pump('${code.substring(1)}\n');
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(tester.takeException(), isNull);
  });

  for (final dark in <bool>[false, true]) {
    testWidgets('golden: diff ${dark ? 'dark' : 'light'}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          brightness: dark ? Brightness.dark : Brightness.light,
          const HighlightedCode(
            code:
                '--- a/x.dart\n+++ b/x.dart\n@@ -7,2 +7,2 @@\n'
                ' void main() {\n-  old();\n+  fresh();\n }',
            language: 'diff',
            title: 'x.dart',
            firstLineNumber: 7,
            config: CodeBlockConfig(
              borderRadius: BorderRadius.zero,
              showLineNumbers: true,
              collapsedLines: 6,
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(HighlightedCode),
        matchesGoldenFile('goldens/diff_${dark ? 'dark' : 'light'}.png'),
      );
    });
  }
}
