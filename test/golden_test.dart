import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:material_ui/material_ui.dart';

const String _sampleSnippet = '''
Future<void> main() async {
  // Fetch greeting message
  final items = <String>['alpha', 'beta', 'gamma'];
  for (final item in items) {
    print('Item: \$item');
  }
}''';

Widget _goldenHarness({
  required Map<String, TextStyle> theme,
  required Brightness brightness,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: brightness),
    home: Scaffold(
      backgroundColor: brightness == Brightness.dark
          ? const Color(0xFF010409)
          : Colors.white,
      body: Center(
        child: SizedBox(
          width: 480,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: HighlightedCode(
              code: _sampleSnippet,
              language: 'dart',
              config: CodeBlockConfig(
                showLineNumbers: true,
                theme: theme,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('golden: github light and dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(520, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.github,
        brightness: Brightness.light,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/github_light.png'),
    );

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.githubDark,
        brightness: Brightness.dark,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/github_dark.png'),
    );
  });

  testWidgets('golden: atom-one light and dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(520, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.atomOneLight,
        brightness: Brightness.light,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/atom_one_light.png'),
    );

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.atomOneDark,
        brightness: Brightness.dark,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/atom_one_dark.png'),
    );
  });

  testWidgets('golden: tokyo-night light and dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(520, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.tokyoNightLight,
        brightness: Brightness.light,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/tokyo_night_light.png'),
    );

    await tester.pumpWidget(
      _goldenHarness(
        theme: CodeBlockThemes.tokyoNightDark,
        brightness: Brightness.dark,
      ),
    );
    await expectLater(
      find.byType(HighlightedCode),
      matchesGoldenFile('goldens/tokyo_night_dark.png'),
    );
  });
}
