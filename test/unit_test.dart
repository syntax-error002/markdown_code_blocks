import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/language_registry.dart';
import 'package:markdown_code_blocks/src/line_utils.dart';

void main() {
  group('Language alias resolution', () {
    test('normalizes common aliases', () {
      expect(resolveLanguageAlias('js'), 'javascript');
      expect(resolveLanguageAlias('JSX'), 'javascript');
      expect(resolveLanguageAlias('ts'), 'typescript');
      expect(resolveLanguageAlias('tsx'), 'typescript');
      expect(resolveLanguageAlias('sh'), 'bash');
      expect(resolveLanguageAlias('shell'), 'bash');
      expect(resolveLanguageAlias('zsh'), 'bash');
      expect(resolveLanguageAlias('yml'), 'yaml');
      expect(resolveLanguageAlias('py'), 'python');
      expect(resolveLanguageAlias('python3'), 'python');
      expect(resolveLanguageAlias('html'), 'xml');
      expect(resolveLanguageAlias('md'), 'markdown');
      expect(resolveLanguageAlias('cs'), 'csharp');
      expect(resolveLanguageAlias('c++'), 'cpp');
      expect(resolveLanguageAlias('rs'), 'rust');
      expect(resolveLanguageAlias('kt'), 'kotlin');
      expect(resolveLanguageAlias('docker'), 'dockerfile');
    });

    test('strips language- prefix and trims whitespace', () {
      expect(resolveLanguageAlias('  language-dart  '), 'dart');
      expect(resolveLanguageAlias('language-JS'), 'javascript');
      expect(resolveLanguageAlias('language-'), isNull);
      expect(resolveLanguageAlias('   '), isNull);
      expect(resolveLanguageAlias(null), isNull);
    });

    test('passes through unknown language names safely', () {
      expect(resolveLanguageAlias('made_up_lang'), 'made_up_lang');
    });
  });

  group('Highlight caching and fallback', () {
    test('returns a cached Highlight instance per mode', () {
      final h1 = getCachedHighlight();
      final h2 = getCachedHighlight();
      expect(identical(h1, h2), isTrue);

      final all1 = getCachedHighlight(allLanguages: true);
      final all2 = getCachedHighlight(allLanguages: true);
      expect(identical(all1, all2), isTrue);
      expect(identical(h1, all1), isFalse);
    });

    test('unknown language falls back to plain text and never throws', () {
      const baseStyle = TextStyle(fontSize: 14, color: Color(0xFF000000));
      final result = highlightCode(
        code: 'let x = 42;',
        rawLanguage: 'nonexistent_xyz_lang',
        theme: CodeBlockThemes.github,
        baseStyle: baseStyle,
      );

      expect(result.isHighlighted, isFalse);
      expect(result.resolvedLanguage, isNull);
      expect(result.span.toPlainText(), 'let x = 42;');
    });

    test('null, empty, and plaintext languages fall back to plain text', () {
      const baseStyle = TextStyle(fontSize: 14);
      for (final lang in <String?>[null, '', '  ', 'plaintext', 'txt']) {
        final result = highlightCode(
          code: 'hello world',
          rawLanguage: lang,
          theme: CodeBlockThemes.github,
          baseStyle: baseStyle,
        );
        expect(result.isHighlighted, isFalse);
        expect(result.span.toPlainText(), 'hello world');
      }
    });

    test('allLanguages enables extended languages beyond common subset', () {
      const baseStyle = TextStyle(fontSize: 14);
      final withoutAll = highlightCode(
        code: 'main = putStrLn "Hello"',
        rawLanguage: 'haskell',
        theme: CodeBlockThemes.github,
        baseStyle: baseStyle,
        allLanguages: false,
      );
      expect(withoutAll.isHighlighted, isFalse);

      final withAll = highlightCode(
        code: 'main = putStrLn "Hello"',
        rawLanguage: 'haskell',
        theme: CodeBlockThemes.github,
        baseStyle: baseStyle,
        allLanguages: true,
      );
      expect(withAll.isHighlighted, isTrue);
      expect(withAll.resolvedLanguage, 'haskell');
    });

    test('highlights 5,000 lines quickly', () {
      final b = StringBuffer();
      for (var i = 0; i < 5000; i++) {
        b.writeln('final int line$i = $i * 2; // comment $i');
      }
      final sw = Stopwatch()..start();
      final res = highlightCode(
        code: b.toString(),
        rawLanguage: 'dart',
        theme: CodeBlockThemes.github,
        baseStyle: const TextStyle(fontSize: 13.5),
      );
      sw.stop();
      expect(res.isHighlighted, isTrue);
      expect(sw.elapsedMilliseconds, lessThan(2500));
    });
  });

  group('Line splitting and line-number math', () {
    test('normalizes CRLF and CR line endings', () {
      expect(normalizeLineEndings('a\r\nb\rc\n'), 'a\nb\nc\n');
    });

    test('strips single trailing parser newline only', () {
      expect(stripTrailingParserNewline('a\nb\n'), 'a\nb');
      expect(stripTrailingParserNewline('a\nb\r\n'), 'a\nb');
      expect(stripTrailingParserNewline('a\n\n'), 'a\n');
      expect(stripTrailingParserNewline('a'), 'a');
      expect(stripTrailingParserNewline(''), '');
    });

    test('splits code lines accurately', () {
      expect(splitCodeLines(''), <String>['']);
      expect(splitCodeLines('one'), <String>['one']);
      expect(splitCodeLines('a\r\nb\nc'), <String>['a', 'b', 'c']);
    });

    test('computes digit counts and formats padded line numbers', () {
      expect(lineNumberDigits(0), 1);
      expect(lineNumberDigits(1), 1);
      expect(lineNumberDigits(9), 1);
      expect(lineNumberDigits(10), 2);
      expect(lineNumberDigits(99), 2);
      expect(lineNumberDigits(100), 3);
      expect(lineNumberDigits(5000), 4);

      expect(formatLineNumber(1, 3), '  1');
      expect(formatLineNumber(42, 3), ' 42');
      expect(formatLineNumber(100, 3), '100');

      expect(buildLineNumberGutterText(3), '1\n2\n3');
      expect(buildLineNumberGutterText(10).split('\n').first, ' 1');
      expect(buildLineNumberGutterText(10).split('\n').last, '10');
    });

    test('splits nested TextSpan trees by newline preserving styles', () {
      const base = TextStyle(fontSize: 14, color: Color(0xFF111111));
      const kw = TextStyle(color: Color(0xFFFF0000));
      const root = TextSpan(
        style: base,
        children: <InlineSpan>[
          TextSpan(text: 'void', style: kw),
          TextSpan(text: ' main() {\n  return;\n}'),
        ],
      );

      final lines = splitTextSpanByLines(root);
      expect(lines.length, 3);
      expect(lines[0].toPlainText(), 'void main() {');
      expect(lines[1].toPlainText(), '  return;');
      expect(lines[2].toPlainText(), '}');

      final firstLineKw = (lines[0].children!.first as TextSpan).style;
      expect(firstLineKw?.color, const Color(0xFFFF0000));
      expect(firstLineKw?.fontSize, 14);
    });

    test('chunks line spans into groups with baseStyle', () {
      const base = TextStyle(fontSize: 14);
      expect(
        chunkLineSpans(
          const <TextSpan>[],
          baseStyle: base,
        ).single.toPlainText(),
        '',
      );

      final spans = List<TextSpan>.generate(
        250,
        (i) => TextSpan(text: 'line $i'),
      );
      final chunks = chunkLineSpans(spans, linesPerChunk: 100, baseStyle: base);
      expect(chunks.length, 3);
      expect(chunks[0].toPlainText().split('\n').length, 100);
      expect(chunks[1].toPlainText().split('\n').length, 100);
      expect(chunks[2].toPlainText().split('\n').length, 50);
    });
  });

  group('Theme selection', () {
    test('exposes at least 6 built-in themes', () {
      expect(CodeBlockThemes.builtIn.length, greaterThanOrEqualTo(6));
      expect(CodeBlockThemes.byName('github'), CodeBlockThemes.github);
      expect(CodeBlockThemes.byName('GITHUB-DARK'), CodeBlockThemes.githubDark);
      expect(
        CodeBlockThemes.byName('atom-one-dark'),
        CodeBlockThemes.atomOneDark,
      );
      expect(
        CodeBlockThemes.byName('atom-one-light'),
        CodeBlockThemes.atomOneLight,
      );
      expect(CodeBlockThemes.byName('monokai'), CodeBlockThemes.monokai);
      expect(CodeBlockThemes.byName('vs2015'), CodeBlockThemes.vs2015);
      expect(CodeBlockThemes.byName('does-not-exist'), isNull);
    });

    test('auto-selects light or dark theme from brightness', () {
      expect(
        CodeBlockThemes.resolve(brightness: Brightness.light),
        CodeBlockThemes.github,
      );
      expect(
        CodeBlockThemes.resolve(brightness: Brightness.dark),
        CodeBlockThemes.githubDark,
      );
    });

    test('prefers custom theme over brightness default', () {
      const custom = <String, TextStyle>{
        'root': TextStyle(
          color: Color(0xFFEEEEEE),
          backgroundColor: Color(0xFF121212),
        ),
      };
      expect(
        CodeBlockThemes.resolve(
          customTheme: custom,
          brightness: Brightness.light,
        ),
        custom,
      );
    });

    test('computes background darkness accurately', () {
      expect(CodeBlockThemes.isDarkBackground(const Color(0xFF0D1117)), isTrue);
      expect(
        CodeBlockThemes.isDarkBackground(const Color(0xFFFFFFFF)),
        isFalse,
      );
    });
  });

  group('CodeBlockConfig', () {
    test('copyWith updates and clears fields properly', () {
      void handler(String _) {}
      final initial = CodeBlockConfig(
        showLanguageLabel: false,
        showCopyButton: false,
        showLineNumbers: true,
        wrapLines: true,
        theme: CodeBlockThemes.monokai,
        textStyle: const TextStyle(fontSize: 16),
        onCopied: handler,
        allLanguages: true,
      );

      final updated = initial.copyWith(
        showLanguageLabel: true,
        clearTheme: true,
        clearTextStyle: true,
        clearOnCopied: true,
      );

      expect(updated.showLanguageLabel, isTrue);
      expect(updated.showCopyButton, isFalse);
      expect(updated.showLineNumbers, isTrue);
      expect(updated.wrapLines, isTrue);
      expect(updated.theme, isNull);
      expect(updated.textStyle, isNull);
      expect(updated.onCopied, isNull);
      expect(updated.allLanguages, isTrue);
      expect(updated == initial, isFalse);

      const a = CodeBlockConfig(showLineNumbers: true);
      const b = CodeBlockConfig(showLineNumbers: true);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a == a.copyWith(showCopyButton: false), isFalse);
      expect(a == a.copyWith(wrapLines: true), isFalse);
      expect(a == a.copyWith(theme: CodeBlockThemes.github), isFalse);
      expect(
        a == a.copyWith(textStyle: const TextStyle(fontSize: 12)),
        isFalse,
      );
      expect(a == a.copyWith(padding: EdgeInsets.zero), isFalse);
      expect(a == a.copyWith(borderRadius: BorderRadius.zero), isFalse);
      expect(
        a == a.copyWith(copiedDuration: const Duration(seconds: 5)),
        isFalse,
      );
      expect(a == a.copyWith(allLanguages: true), isFalse);

      final withHeader = a.copyWith(
        headerBuilder: (_, _) => const SizedBox.shrink(),
      );
      expect(withHeader.headerBuilder, isNotNull);
      expect(
        withHeader.copyWith(clearHeaderBuilder: true).headerBuilder,
        isNull,
      );
    });
  });
}
