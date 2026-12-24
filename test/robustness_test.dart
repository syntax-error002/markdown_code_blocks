import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/language_registry.dart';

const List<String> _languages = <String>[
  ...<String>[
    'bash',
    'c',
    'cpp',
    'csharp',
    'css',
    'dart',
    'diff',
    'dockerfile',
  ],
  ...<String>['go', 'ini', 'java', 'javascript', 'json', 'kotlin', 'makefile'],
  ...<String>['markdown', 'php', 'powershell', 'python', 'ruby', 'rust'],
  ...<String>['scss', 'sql', 'swift', 'typescript', 'xml', 'yaml'],
];

/// Pieces of syntax that open, close, and confuse the modes of a highlighter.
const List<String> _atoms = <String>[
  ...<String>['/*', '*/', '//', '#', '"', "'", '"""', "'''", '`', '{', '}'],
  ...<String>['(', ')', '[', ']', '<', '>', '</', '/>', '<?php', '?>', '<!--'],
  ...<String>['-->', r'${', r'$', r'\', '\n', '\n\n', '\t', ' ', '=', '=>'],
  ...<String>['class ', 'if ', '0x1F', '3.1e-5', '@', '::', 'é', '中文', '😀'],
  ...<String>['\u0000', 'foo', '<<EOF\n', 'r#"', '%w[', '=begin\n', '- ', '+'],
  ...<String>['---\n', '<script>', '</script>', '```', ';', ',', '&amp;', '|'],
];

String _render(String code, String language) => highlightCode(
  code: code,
  rawLanguage: language,
  theme: CodeBlockThemes.github,
  baseStyle: const TextStyle(),
).span.toPlainText();

Widget _app(String code, {CodeBlockConfig config = const CodeBlockConfig()}) =>
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: HighlightedCode(code: code, language: 'dart', config: config),
        ),
      ),
    );

void main() {
  test('highlighting never changes the text, in any language', () {
    final random = Random(1);
    for (final language in _languages) {
      for (var i = 0; i < 60; i++) {
        final code = List<String>.generate(
          5 + random.nextInt(80),
          (_) => _atoms[random.nextInt(_atoms.length)],
        ).join();
        expect(_render(code, language), code, reason: language);
      }
    }
  });

  test('keeps characters that re_highlight drops', () {
    for (final code in <String>['a[', 'a {}\nb[\nc {}', '[=begin\n]']) {
      expect(_render(code, 'css'), code);
      expect(_render(code, 'scss'), code);
    }
  });

  test('long tokens keep their text and one style, without the slowness', () {
    final token = 'abcDEF123_' * 3500;
    for (final code in <String>[
      'final a = "$token"; // x',
      'KEY=$token\nB=$token',
      token,
    ]) {
      for (final language in <String>['dart', 'ini', 'php', 'c', 'java']) {
        // Took minutes for some languages when the whole token was matched.
        expect(_render(code, language), code);
      }
    }
    final styles = <TextStyle?>{};
    highlightCode(
      code: 'final a = "$token";',
      rawLanguage: 'dart',
      theme: CodeBlockThemes.github,
      baseStyle: const TextStyle(),
    ).span.visitChildren((span) {
      if ((span as TextSpan).text?.contains('DEF') ?? false) {
        styles.add(span.style);
      }
      return true;
    });
    expect(styles, <TextStyle?>{CodeBlockThemes.github['string']});
  });

  testWidgets('an emoji cut in half by a stream does not throw', (
    tester,
  ) async {
    for (final prefix in <String>['// ', '${'final a = 1;\n' * 200}// ']) {
      for (final code in <String>[
        prefix,
        '$prefix\uD83D',
        '$prefix😀',
        '$prefix😀 done',
        '$prefix\uDE00 broken',
      ]) {
        await tester.pumpWidget(_app(code));
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('expanding lasts while code grows, not for other code', (
    tester,
  ) async {
    const config = CodeBlockConfig(collapsedLines: 2);
    await tester.pumpWidget(_app('a\nb\nc', config: config));
    await tester.tap(find.text('Show more'));
    await tester.pump();
    await tester.pumpWidget(_app('a\nb\nc\nd', config: config));
    expect(find.text('Show less'), findsOneWidget);
    await tester.pumpWidget(_app('x\ny\nz', config: config));
    expect(find.text('Show more'), findsOneWidget);
  });

  testWidgets('random changes in every setting never throw', (tester) async {
    final random = Random(7);
    var code = '';
    var config = const CodeBlockConfig();
    var width = 300.0;
    for (var i = 0; i < 300; i++) {
      switch (random.nextInt(9)) {
        case 0:
          config = config.copyWith(wrapLines: !config.wrapLines);
        case 1:
          config = config.copyWith(showLineNumbers: !config.showLineNumbers);
        case 2:
          config = config.copyWith(collapsedLines: 1 + random.nextInt(60));
        case 3:
          config = config.copyWith(clearCollapsedLines: true);
        case 4:
          width = 120 + random.nextInt(400).toDouble();
        case 5 when random.nextInt(5) == 0:
          code = code.substring(0, random.nextInt(code.length + 1));
        default:
          code += List<String>.generate(
            random.nextInt(50),
            (_) => _atoms[random.nextInt(_atoms.length)],
          ).join();
      }
      await tester.pumpWidget(
        Center(
          child: SizedBox(
            width: width,
            child: _app(code, config: config),
          ),
        ),
      );
      await tester.pump(Duration(milliseconds: random.nextInt(120)));
      expect(tester.takeException(), isNull, reason: 'step $i, $config');
    }
  });
}
