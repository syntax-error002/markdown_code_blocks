import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

/// Selects the whole block and returns what the copy shortcut puts on the
/// clipboard.
Future<String?> _selectAllAndCopy(
  WidgetTester tester,
  String code,
  CodeBlockConfig config,
) async {
  String? copied;
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: HighlightedCode(code: code, language: 'dart', config: config),
        ),
      ),
    ),
  );
  final firstLine = find.textContaining('void main', findRichText: true).last;
  await tester.tapAt(
    tester.getTopLeft(firstLine) + const Offset(10, 8),
    kind: PointerDeviceKind.mouse,
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
  await tester.pump();
  return copied;
}

void main() {
  const short = 'void main() {\n  run();\n\n\n  stop();\n}';
  final long = List<String>.generate(
    350,
    (i) => i == 0 ? 'void main() {' : (i % 7 == 0 ? '' : 'final v$i = $i;'),
  ).join('\n');

  for (final wrap in <bool>[false, true]) {
    for (final numbers in <bool>[false, true]) {
      final config = CodeBlockConfig(wrapLines: wrap, showLineNumbers: numbers);
      testWidgets('selected text keeps its line breaks '
          '(wrapLines: $wrap, showLineNumbers: $numbers)', (tester) async {
        expect(await _selectAllAndCopy(tester, short, config), short);
        expect(await _selectAllAndCopy(tester, long, config), long);
      }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
    }
  }
}
