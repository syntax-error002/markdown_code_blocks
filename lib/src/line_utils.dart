import 'package:flutter/painting.dart';

/// Normalizes CRLF (`\r\n`) and lone CR (`\r`) line endings to `\n`.
String normalizeLineEndings(String code) {
  return code.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
}

/// Strips a single trailing newline added by Markdown fenced-block parsers.
String stripTrailingParserNewline(String code) {
  if (code.endsWith('\r\n')) {
    return code.substring(0, code.length - 2);
  }
  if (code.endsWith('\n')) {
    return code.substring(0, code.length - 1);
  }
  return code;
}

/// Splits [code] into logical lines after normalizing line endings.
///
/// An empty string returns a single empty line `['']`.
List<String> splitCodeLines(String code) {
  return normalizeLineEndings(code).split('\n');
}

/// Returns the number of digits needed to represent [lineCount] in a gutter.
int lineNumberDigits(int lineCount) {
  if (lineCount <= 0) {
    return 1;
  }
  return lineCount.toString().length;
}

/// Formats a 1-based [lineNumber] padded to [digits] width.
String formatLineNumber(int lineNumber, int digits) {
  return lineNumber.toString().padLeft(digits);
}

/// Builds a multi-line string of [lineCount] right-aligned line numbers,
/// beginning at [first].
String buildLineNumberGutterText(int lineCount, {int first = 1}) {
  final count = lineCount < 1 ? 1 : lineCount;
  final last = first + count - 1;
  final digits = lineNumberDigits(last);
  final buffer = StringBuffer();
  for (var i = first; i <= last; i++) {
    if (i > first) {
      buffer.write('\n');
    }
    buffer.write(formatLineNumber(i, digits));
  }
  return buffer.toString();
}

/// Splits a potentially nested [TextSpan] tree on `'\n'` boundaries into
/// one [TextSpan] per logical line, preserving inherited [TextStyle]s.
List<TextSpan> splitTextSpanByLines(TextSpan root) {
  final lines = <List<TextSpan>>[<TextSpan>[]];

  void visit(TextSpan node, TextStyle? inheritedStyle) {
    final effectiveStyle = inheritedStyle != null
        ? inheritedStyle.merge(node.style)
        : node.style;

    final text = node.text;
    if (text != null && text.isNotEmpty) {
      final parts = text.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) {
          lines.add(<TextSpan>[]);
        }
        final part = parts[i];
        if (part.isNotEmpty) {
          lines.last.add(TextSpan(text: part, style: effectiveStyle));
        }
      }
    }

    final children = node.children;
    if (children != null) {
      for (final child in children) {
        if (child is TextSpan) {
          visit(child, effectiveStyle);
        }
      }
    }
  }

  visit(root, null);

  return lines
      .map((lineSpans) {
        if (lineSpans.isEmpty) {
          return TextSpan(text: '', style: root.style);
        }
        if (lineSpans.length == 1) {
          return lineSpans.first;
        }
        return TextSpan(children: lineSpans, style: root.style);
      })
      .toList(growable: false);
}

/// Groups a list of per-line [TextSpan]s into chunks of [linesPerChunk] lines,
/// joining lines inside each chunk with `'\n'` so large code blocks lay out
/// across multiple small paragraphs instead of one huge paragraph.
List<TextSpan> chunkLineSpans(
  List<TextSpan> lineSpans, {
  int linesPerChunk = 100,
  TextStyle? baseStyle,
}) {
  if (lineSpans.isEmpty) {
    return <TextSpan>[TextSpan(text: '', style: baseStyle)];
  }
  final chunks = <TextSpan>[];
  for (var start = 0; start < lineSpans.length; start += linesPerChunk) {
    final end = (start + linesPerChunk).clamp(0, lineSpans.length);
    final children = <InlineSpan>[];
    for (var i = start; i < end; i++) {
      if (i > start) {
        children.add(TextSpan(text: '\n', style: baseStyle));
      }
      children.add(lineSpans[i]);
    }
    chunks.add(TextSpan(children: children, style: baseStyle));
  }
  return chunks;
}

final RegExp _highlightedLinesPattern = RegExp(r'\{([\d,\s-]+)\}');

/// Parses the line ranges of a fence info string such as `dart {1,3-5}`.
///
/// Lines outside `1..lineCount` are dropped, so a huge range is harmless.
Set<int> parseHighlightedLines(String info, int lineCount) {
  final match = _highlightedLinesPattern.firstMatch(info);
  if (match == null) {
    return const <int>{};
  }
  final result = <int>{};
  for (final part in match[1]!.split(',')) {
    final bounds = part.split('-').map((s) => int.tryParse(s.trim())).toList();
    final start = bounds.first;
    final end = bounds.last;
    if (bounds.length > 2 || start == null || end == null) {
      continue;
    }
    for (var i = start < 1 ? 1 : start; i <= end && i <= lineCount; i++) {
      result.add(i);
    }
  }
  return result;
}

/// Sorts the [lines] of a diff into added and removed 1-based line numbers.
({Set<int> added, Set<int> removed}) classifyDiffLines(List<String> lines) {
  final added = <int>{};
  final removed = <int>{};
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    // File headers are a pair, which tells them apart from a removed line
    // that itself begins with dashes.
    if (line.startsWith('--- ') &&
        i + 1 < lines.length &&
        lines[i + 1].startsWith('+++ ')) {
      i++;
    } else if (line.startsWith('+')) {
      added.add(i + 1);
    } else if (line.startsWith('-')) {
      removed.add(i + 1);
    }
  }
  return (added: added, removed: removed);
}
