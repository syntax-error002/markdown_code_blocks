/// Runs of characters long enough to be an encoded blob, not an identifier.
final RegExp _longRun = RegExp(r'[\w.-]{256,}');
const int _keptRunLength = 64;

/// Lines the pieces of text a highlighter reports up with the original code.
///
/// Shown code must match its source exactly, but `re_highlight` drops a
/// character at some syntax errors and can cut a surrogate pair in half. It is
/// also far slower than linear on long unbroken runs, such as keys and encoded
/// images, so it is given [shortened] code without the rest of those runs.
class SourceMap {
  /// Prepares [source] for highlighting.
  SourceMap(this.source) {
    final buffer = StringBuffer();
    var copied = 0;
    for (final run in _longRun.allMatches(source)) {
      final cut = run.start + _keptRunLength;
      buffer.write(source.substring(copied, cut));
      copied = run.end;
      _cuts.add((offset: buffer.length, removed: run.end - cut));
    }
    if (copied == 0) {
      shortened = source;
    } else {
      buffer.write(source.substring(copied));
      shortened = buffer.toString();
    }
  }

  /// The original code.
  final String source;

  /// The code to highlight.
  late final String shortened;

  final List<({int offset, int removed})> _cuts =
      <({int offset, int removed})>[];
  int _nextCut = 0;
  int _removed = 0;
  int _shortenedOffset = 0;
  int _sourceOffset = 0;

  /// Returns the original text for [text], the next piece of [shortened].
  ///
  /// Together with [rest], the returned pieces always add up to [source].
  String take(String text) {
    if (shortened.startsWith(text, _shortenedOffset)) {
      _shortenedOffset += text.length;
    } else {
      // Skip over whatever was dropped; it becomes part of this piece.
      for (var i = 0; i < text.length; i++) {
        final found = shortened.indexOf(text[i], _shortenedOffset);
        if (found < 0) {
          break;
        }
        _shortenedOffset = found + 1;
      }
    }
    while (_nextCut < _cuts.length &&
        _cuts[_nextCut].offset <= _shortenedOffset) {
      _removed += _cuts[_nextCut].removed;
      _nextCut++;
    }
    var end = _shortenedOffset + _removed;
    if (end > 0 &&
        end < source.length &&
        _isHighSurrogate(source.codeUnitAt(end - 1)) &&
        _isLowSurrogate(source.codeUnitAt(end))) {
      end++;
    }
    return _advanceTo(end);
  }

  /// The text that no piece has covered.
  String rest() => _advanceTo(source.length);

  String _advanceTo(int end) {
    if (end <= _sourceOffset) {
      return '';
    }
    final piece = source.substring(_sourceOffset, end);
    _sourceOffset = end;
    return piece;
  }
}

final RegExp _loneSurrogate = RegExp(
  r'[\uD800-\uDBFF](?![\uDC00-\uDFFF])|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]',
);

/// Makes [text] safe to paint: Flutter throws on half a surrogate pair.
///
/// A half at the very end is left out rather than replaced, since the other
/// half is usually the next thing to arrive in a stream.
String toWellFormed(String text) {
  if (text.isNotEmpty && _isHighSurrogate(text.codeUnitAt(text.length - 1))) {
    text = text.substring(0, text.length - 1);
  }
  return text.replaceAll(_loneSurrogate, '\uFFFD');
}

bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit < 0xDC00;

bool _isLowSurrogate(int unit) => unit >= 0xDC00 && unit < 0xE000;
