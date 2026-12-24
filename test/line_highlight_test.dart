// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/line_utils.dart';

void main() {
  test('parses line ranges', () {
    expect(parseHighlightedLines('dart {1,3-5}', 10), <int>{1, 3, 4, 5});
    expect(parseHighlightedLines('dart { 2 , 4 - 5 }', 10), <int>{2, 4, 5});
    expect(parseHighlightedLines('dart', 10), isEmpty);
    expect(parseHighlightedLines('dart {}', 10), isEmpty);
    expect(parseHighlightedLines('dart {a}', 10), isEmpty);
    expect(parseHighlightedLines('dart {-,5-2,1-2-3}', 10), isEmpty);
    expect(parseHighlightedLines('dart {0-999999999999}', 3), <int>{1, 2, 3});
    expect(parseHighlightedLines('dart {99999999999999999999999}', 3), isEmpty);
  });

  for (final info in <String>['dart {1,3}', 'dart{1,3}', 'dart{1, 3}']) {
    testWidgets('reads them from the fence "$info"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: '```$info\na();\nb();\nc();\n```',
            builders: MarkdownCodeBlocks.builders(),
          ),
        ),
      );
      final block = tester.widget<HighlightedCode>(
        find.byType(HighlightedCode),
      );
      expect(block.language, 'dart');
      expect(block.highlightedLines, <int>{1, 3});
    });
  }

  for (final wrap in <bool>[false, true]) {
    for (final numbers in <bool>[false, true]) {
      testWidgets('golden: wrapLines $wrap, showLineNumbers $numbers', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(360, 260));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: HighlightedCode(
                code:
                    'void main() {\n'
                    "  print('a line that is too long to fit');\n"
                    '\n'
                    '  run();\n'
                    '}',
                language: 'dart',
                highlightedLines: const <int>{2, 4},
                config: CodeBlockConfig(
                  // Rounded corners are anti-aliased differently across
                  // Flutter versions.
                  borderRadius: BorderRadius.zero,
                  wrapLines: wrap,
                  showLineNumbers: numbers,
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(HighlightedCode),
          matchesGoldenFile(
            'goldens/highlighted_lines_'
            '${wrap ? 'wrap' : 'scroll'}${numbers ? '_numbers' : ''}.png',
          ),
        );
      });
    }
  }

  testWidgets('labels can be translated', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HighlightedCode(
            code: 'x',
            language: 'dart',
            config: CodeBlockConfig(
              labels: CodeBlockLabels(
                copy: 'Copiar código',
                copied: 'Copiado',
                codeBlock: 'Bloque de código',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Bloque de código, dart'), findsOneWidget);
    expect(find.bySemanticsLabel('Copiar código'), findsOneWidget);
    await tester.tap(find.byTooltip('Copiar código'));
    await tester.pump();
    expect(find.text('Copiado'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
