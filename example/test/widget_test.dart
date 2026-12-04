import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks_example/main.dart';

void main() {
  testWidgets('example app renders markdown and standalone views', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('markdown_code_blocks'), findsOneWidget);
    expect(find.text('Markdown'), findsOneWidget);

    await tester.tap(find.text('HighlightedCode'));
    await tester.pumpAndSettle();

    expect(find.text('Standalone HighlightedCode Widget'), findsOneWidget);
  });
}
