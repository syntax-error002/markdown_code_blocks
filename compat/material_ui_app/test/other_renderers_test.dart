// markdown_widget itself only works in apps built on this library.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_widget/markdown_widget.dart' as mw;
import 'package:material_ui/material_ui.dart';

const String _markdown = '''
Hello

```dart {1,3} title="lib/main.dart"
void main() {
  run();
}
```
''';

void main() {
  Future<HighlightedCode> pump(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(app);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    return tester.widget<HighlightedCode>(find.byType(HighlightedCode));
  }

  testWidgets('gpt_markdown', (tester) async {
    final block = await pump(
      tester,
      MaterialApp(
        home: Scaffold(
          body: GptMarkdown(
            _markdown,
            codeBuilder: (context, name, code, closed) =>
                HighlightedCode.fromFence(info: name, code: code),
          ),
        ),
      ),
    );
    expect(block.code, 'void main() {\n  run();\n}');
    expect(block.language, 'dart');
    expect(block.title, 'lib/main.dart');
    expect(block.highlightedLines, <int>{1, 3});
  });

  testWidgets('markdown_widget', (tester) async {
    final block = await pump(
      tester,
      legacy.MaterialApp(
        home: legacy.Scaffold(
          body: mw.MarkdownBlock(
            data: _markdown,
            config: mw.MarkdownConfig(
              configs: [
                mw.PreConfig(
                  builder: (code, language) => HighlightedCode(
                    code: code.trimRight(),
                    language: language,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(block.code, 'void main() {\n  run();\n}');
    expect(block.language, 'dart');
  });
}
