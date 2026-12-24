import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks_example/main.dart';

void main() {
  testWidgets('example app renders markdown and standalone views', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('markdown_code_blocks'), findsOneWidget);
    expect(find.text('Markdown'), findsOneWidget);

    // Let the simulated chat reply finish.
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.text('Replay (simulated reply)'), findsOneWidget);
    expect(find.byType(HighlightedCode), findsOneWidget);

    await tester.tap(find.text('HighlightedCode'));
    await tester.pumpAndSettle();

    expect(find.text('Standalone HighlightedCode Widget'), findsOneWidget);
  });
}
