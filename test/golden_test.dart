import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

/// Allows minor cross-platform font/anti-aliasing rasterization differences
/// (~2% between Windows and Linux CI) while still catching layout, color, or
/// rendering regressions.
const double _kCrossPlatformGoldenTolerance = 0.03;

class _TolerantGoldenFileComparator extends LocalFileComparator {
  _TolerantGoldenFileComparator(super.testFile, this._precisionTolerance)
    : assert(
        0 <= _precisionTolerance && _precisionTolerance <= 1,
        'precisionTolerance must be between 0 and 1',
      );

  final double _precisionTolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= _precisionTolerance;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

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
              config: CodeBlockConfig(showLineNumbers: true, theme: theme),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    final previousComparator = goldenFileComparator;
    if (previousComparator is LocalFileComparator) {
      goldenFileComparator = _TolerantGoldenFileComparator(
        previousComparator.basedir.resolve('golden_test.dart'),
        _kCrossPlatformGoldenTolerance,
      );
      addTearDown(() => goldenFileComparator = previousComparator);
    }
  });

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
