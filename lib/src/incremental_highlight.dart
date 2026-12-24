import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'language_registry.dart';
import 'line_selection.dart';
import 'line_utils.dart';

/// Highlighted code that stays cheap to update while text is appended to it,
/// as when a chat reply streams in.
///
/// Highlighting always covers the whole block, so doing it for every token of
/// a long block drops frames. Appended text is instead shown unstyled right
/// away, and [update] asks the caller to run [catchUp] shortly after. The
/// result after [catchUp] is always identical to highlighting from scratch.
class IncrementalHighlight {
  /// Blocks shorter than this are cheap enough to highlight on every update.
  static const int minDeferredLength = 2000;

  /// Blocks with more lines than this are split into several paragraphs, so
  /// that appending only lays out the last one.
  static const int linesPerParagraph = 50;

  static const Duration _minDelay = Duration(milliseconds: 100);
  static const Duration _maxDelay = Duration(seconds: 3);

  String? _source;
  String? _language;
  bool? _allLanguages;
  Map<String, TextStyle>? _theme;
  TextStyle _baseStyle = const TextStyle();

  String _code = '';
  String _highlightedCode = '';
  TextSpan _highlightedSpan = const TextSpan(text: '');
  bool _isHighlighted = false;
  Duration _lastCost = Duration.zero;

  /// The code split into lines, at least one.
  List<String> get lines => _lines;
  List<String> _lines = const <String>[''];

  List<TextSpan>? _highlightedLineSpans;
  List<TextSpan>? _lineSpans;
  List<TextSpan>? _paragraphs;
  int _reusableParagraphs = 0;

  /// How long to wait before [catchUp]: long enough that highlighting takes
  /// only a small share of the time, however large the block is.
  Duration get catchUpDelay {
    final delay = _lastCost * 8;
    if (delay < _minDelay) {
      return _minDelay;
    }
    return delay > _maxDelay ? _maxDelay : delay;
  }

  /// Applies new inputs. Returns `true` when appended text is still unstyled
  /// and [catchUp] should be called after [catchUpDelay].
  bool update({
    required String code,
    required String? language,
    required bool allLanguages,
    required Map<String, TextStyle> theme,
    required TextStyle baseStyle,
  }) {
    final sameStyle =
        _language == language &&
        _allLanguages == allLanguages &&
        mapEquals(_theme, theme) &&
        _baseStyle == baseStyle;
    if (sameStyle && _source == code) {
      return _highlightedCode.length != _code.length;
    }
    _source = code;
    _language = language;
    _allLanguages = allLanguages;
    _theme = theme;
    _baseStyle = baseStyle;

    final previousCode = _code;
    final previousLineCount = _lines.length;
    _code = normalizeLineEndings(code);
    _lines = _code.split('\n');

    if (sameStyle &&
        _isHighlighted &&
        _code.length >= minDeferredLength &&
        _code.startsWith(previousCode)) {
      // Everything before the previously last line is unchanged.
      _reusableParagraphs = math.min(
        _reusableParagraphs,
        (previousLineCount - 1) ~/ linesPerParagraph,
      );
      _lineSpans = null;
      return _code.length != _highlightedCode.length;
    }
    catchUp();
    return false;
  }

  /// Highlights the complete current code.
  void catchUp() {
    final stopwatch = Stopwatch()..start();
    final result = highlightCode(
      code: _code,
      rawLanguage: _language,
      theme: _theme!,
      baseStyle: _baseStyle,
      allLanguages: _allLanguages!,
    );
    _lastCost = stopwatch.elapsed;
    _highlightedCode = _code;
    _highlightedSpan = result.span;
    _isHighlighted = result.isHighlighted;
    _highlightedLineSpans = null;
    _lineSpans = null;
    _paragraphs = null;
    _reusableParagraphs = 0;
  }

  /// One span per entry of [lines].
  List<TextSpan> get lineSpans => _lineSpans ??= _buildLineSpans();

  List<TextSpan> _buildLineSpans() {
    final highlighted = _highlightedLineSpans ??= splitTextSpanByLines(
      _highlightedSpan,
    );
    if (_code.length == _highlightedCode.length) {
      return highlighted;
    }
    final tail = _code.substring(_highlightedCode.length).split('\n');
    return <TextSpan>[
      ...highlighted.take(highlighted.length - 1),
      TextSpan(
        style: _baseStyle,
        children: <TextSpan>[
          highlighted.last,
          TextSpan(text: tail.first),
        ],
      ),
      for (final line in tail.skip(1)) TextSpan(text: line, style: _baseStyle),
    ];
  }

  /// The code as paragraphs of whole lines, stacked vertically.
  ///
  /// Paragraphs that an append did not touch are the same instances as before.
  List<TextSpan> get paragraphs {
    final previous = _paragraphs;
    if (previous != null && _reusableParagraphs >= previous.length) {
      return previous;
    }
    final List<TextSpan> result;
    if (_lines.length <= linesPerParagraph) {
      result = <TextSpan>[
        if (_code.length == _highlightedCode.length)
          _highlightedSpan
        else
          TextSpan(
            style: _baseStyle,
            children: <TextSpan>[
              _highlightedSpan,
              TextSpan(text: _code.substring(_highlightedCode.length)),
            ],
          ),
      ];
    } else {
      final reused = previous == null ? 0 : _reusableParagraphs;
      result = <TextSpan>[
        ...?previous?.take(reused),
        ...chunkLineSpans(
          lineSpans.sublist(reused * linesPerParagraph),
          linesPerChunk: linesPerParagraph,
          baseStyle: _baseStyle,
        ),
      ];
      if (_lines.length % linesPerParagraph == 1 && _lines.last.isEmpty) {
        result.last = TextSpan(text: blankLinePlaceholder, style: _baseStyle);
      }
    }
    _reusableParagraphs = result.length;
    return _paragraphs = result;
  }
}
