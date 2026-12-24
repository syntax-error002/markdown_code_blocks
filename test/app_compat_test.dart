// The package must work in whatever app hosts it. `flutter/material.dart`
// apps, Cupertino apps, and plain `WidgetsApp`s are covered here; apps built
// on `material_ui` are covered in `compat/material_ui_app`, because that
// package needs a newer Flutter than this one does.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoApp;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

const String _markdown = 'Hi\n\n```dart\nvoid main() {}\n```\n';

Color? _blockColor(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(HighlightedCode),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color;
}

void main() {
  for (final brightness in Brightness.values) {
    final expected = CodeBlockThemes.resolve(brightness: brightness);

    testWidgets('README setup works in a ${brightness.name} MaterialApp', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: MarkdownBody(
              data: _markdown,
              builders: MarkdownCodeBlocks.builders(
                const CodeBlockConfig(showLineNumbers: true),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(_blockColor(tester), expected['root']!.backgroundColor);
    });

    testWidgets('follows ${brightness.name} text color without a Theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, child) => Overlay(
            initialEntries: <OverlayEntry>[
              OverlayEntry(
                builder: (context) => DefaultTextStyle(
                  style: TextStyle(
                    color: brightness == Brightness.dark
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF000000),
                  ),
                  child: const HighlightedCode(
                    code: 'void main() {}',
                    language: 'dart',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(_blockColor(tester), expected['root']!.backgroundColor);
    });
  }

  testWidgets('renders in a CupertinoApp', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: HighlightedCode(code: 'void main() {}', language: 'dart'),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(HighlightedCode), findsOneWidget);
  });
}
