import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:material_ui/material_ui.dart';

const String _markdown = 'Hi\n\n```dart\nvoid main() {}\n```\n';

Widget _app(
  Brightness brightness, {
  bool bridge = false,
  bool wrapLines = false,
}) => MaterialApp(
  theme: ThemeData(brightness: brightness),
  builder: !bridge
      ? null
      // ignore: deprecated_member_use
      : (context, child) => MaterialUiCompatibilityBridge(child: child!),
  home: Scaffold(
    body: MarkdownBody(
      data: _markdown,
      builders: MarkdownCodeBlocks.builders(
        CodeBlockConfig(showLineNumbers: true, wrapLines: wrapLines),
      ),
    ),
  ),
);

void main() {
  for (final brightness in Brightness.values) {
    for (final bridge in <bool>[false, true]) {
      testWidgets('README setup, ${brightness.name}, bridge: $bridge', (
        tester,
      ) async {
        await tester.pumpWidget(_app(brightness, bridge: bridge));
        expect(tester.takeException(), isNull);

        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(HighlightedCode),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(
          (box.decoration as BoxDecoration).color,
          CodeBlockThemes.resolve(
            brightness: brightness,
          )['root']!.backgroundColor,
        );
      });
    }
  }

  testWidgets('copy button works', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    await tester.pumpWidget(_app(Brightness.light));
    await tester.tap(find.byTooltip('Copy code'));
    await tester.pump();
    expect(copied, 'void main() {}');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('selection toolbar opens', (tester) async {
    await tester.pumpWidget(_app(Brightness.light));
    final code = find.textContaining('void main', findRichText: true).last;
    // Flutter skips the toolbar on the first right click inside nested
    // selection containers such as scroll views.
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(
        tester.getTopLeft(code) + const Offset(10, 8),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(seconds: 1));
    }
    expect(tester.takeException(), isNull);
    expect(
      find.textContaining(RegExp('select all', caseSensitive: false)),
      findsOneWidget,
    );
  }, variant: TargetPlatformVariant.desktop());
}
