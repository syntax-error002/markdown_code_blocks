import 'package:flutter/widgets.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';
import 'package:markdown_code_blocks/src/incremental_highlight.dart';
import 'package:markdown_code_blocks/src/line_selection.dart';

const TextStyle _base = TextStyle(fontSize: 14);

bool _update(IncrementalHighlight h, String code, {String language = 'dart'}) =>
    h.update(
      code: code,
      language: language,
      allLanguages: false,
      theme: CodeBlockThemes.github,
      baseStyle: _base,
    );

String _plain(List<TextSpan> spans) => spans
    .map((s) => s.toPlainText())
    .join('\n')
    .replaceAll(blankLinePlaceholder, '');

/// Multi-line comments, strings, and blank lines: text whose styling depends
/// on what came before it.
String _code(int lines) => List<String>.generate(
  lines,
  (i) => switch (i % 6) {
    0 => '/* block $i',
    1 => '   still a comment */',
    2 => "final s$i = '''multi",
    3 => "line''';",
    4 => '',
    _ => 'void f$i() => print($i);',
  },
).join('\n');

void main() {
  group('IncrementalHighlight', () {
    test('streamed code always matches the input and ends up identical to '
        'highlighting from scratch', () {
      final code = _code(170);
      final streamed = IncrementalHighlight();
      var deferred = 0;
      for (var end = 0; end < code.length; end += 7) {
        final part = code.substring(0, end);
        if (_update(streamed, part)) {
          deferred++;
        }
        expect(_plain(streamed.paragraphs), part);
        expect(_plain(streamed.lineSpans), part);
        if (deferred % 20 == 19) {
          streamed.catchUp();
        }
      }
      expect(deferred, greaterThan(50));
      if (_update(streamed, code)) {
        streamed.catchUp();
      }

      final fresh = IncrementalHighlight();
      expect(_update(fresh, code), isFalse);
      expect(streamed.paragraphs, fresh.paragraphs);
      expect(streamed.lineSpans, fresh.lineSpans);
    });

    test('appending keeps the finished paragraphs', () {
      final h = IncrementalHighlight();
      final code = _code(170);
      _update(h, code);
      final before = h.paragraphs;
      expect(_update(h, '$code\nmore'), isTrue);
      final after = h.paragraphs;
      for (var i = 0; i < before.length - 1; i++) {
        expect(identical(before[i], after[i]), isTrue);
      }
    });

    test('two appends between builds do not lose text', () {
      final h = IncrementalHighlight();
      final code = _code(170);
      _update(h, code);
      expect(_plain(h.paragraphs), code);
      final one = '$code\n${_code(80)}';
      final two = '$one\n${_code(80)}';
      _update(h, one);
      _update(h, two);
      expect(_plain(h.paragraphs), two);
    });

    test('edits, language changes, and short code highlight immediately', () {
      final h = IncrementalHighlight();
      expect(_update(h, 'void main'), isFalse);
      expect(_update(h, 'void main() {}'), isFalse);
      final code = _code(170);
      expect(_update(h, code), isFalse);
      expect(_update(h, code.replaceFirst('block', 'x')), isFalse);
      expect(_update(h, '$code\nmore', language: 'java'), isFalse);
    });
  });

  testWidgets('a reply streaming through MarkdownBody catches up', (
    tester,
  ) async {
    Widget app(String code) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Overlay(
          initialEntries: <OverlayEntry>[
            OverlayEntry(
              builder: (_) => SingleChildScrollView(
                child: _Rebuilder(key: _rebuilder, initial: code),
              ),
            ),
          ],
        ),
      ),
    );

    final code = _code(170);
    await tester.pumpWidget(app(code));
    final state = tester.state(find.byType(HighlightedCode));

    // No closing fence yet, exactly as it arrives from a model.
    _rebuilder.currentState!.show('$code\nclass Added {}');
    await tester.pump();
    expect(tester.state(find.byType(HighlightedCode)), same(state));

    TextStyle? styleOfAddedKeyword() {
      TextStyle? style;
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        text.textSpan?.visitChildren((span) {
          if (span is TextSpan && (span.text ?? '').contains('class')) {
            style = span.style;
          }
          return true;
        });
      }
      return style;
    }

    final keyword = CodeBlockThemes.github['keyword']!.color;
    expect(find.textContaining('Added'), findsOneWidget);
    expect(styleOfAddedKeyword()?.color, isNot(keyword));
    await tester.pump(const Duration(seconds: 3));
    expect(styleOfAddedKeyword()?.color, keyword);
  });
}

final GlobalKey<_RebuilderState> _rebuilder = GlobalKey<_RebuilderState>();

class _Rebuilder extends StatefulWidget {
  const _Rebuilder({super.key, required this.initial});

  final String initial;

  @override
  State<_Rebuilder> createState() => _RebuilderState();
}

class _RebuilderState extends State<_Rebuilder> {
  late String _code = widget.initial;

  void show(String code) => setState(() => _code = code);

  @override
  Widget build(BuildContext context) => MarkdownBody(
    data: 'Here you go:\n\n```dart\n$_code',
    builders: MarkdownCodeBlocks.builders(),
  );
}
