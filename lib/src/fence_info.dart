import 'line_utils.dart';

/// What the text after an opening code fence says about the block, such as
/// `dart {1,3-5} title="lib/main.dart" start=10`.
class FenceInfo {
  const FenceInfo._({
    this.language,
    this.title,
    this.firstLineNumber = 1,
    this.highlightedLines = const <int>{},
  });

  /// Parses [info]. Anything that is not recognized is ignored.
  factory FenceInfo.parse(String info, {required int lineCount}) {
    final titleMatch = _title.firstMatch(info);
    // A title may contain braces or spaces, so it is taken out first.
    final rest = titleMatch == null
        ? info
        : info.replaceRange(titleMatch.start, titleMatch.end, ' ');

    // `dart:lib/main.dart` is how several AI models name the file.
    final tag = rest.trimLeft().split(_tagEnd).first;
    final colon = tag.indexOf(':');
    final language = colon < 0 ? tag : tag.substring(0, colon);
    final path = colon < 0 ? '' : tag.substring(colon + 1);

    final title = titleMatch?[1] ?? titleMatch?[2] ?? titleMatch?[3] ?? path;
    final start = _start.firstMatch(rest);
    return FenceInfo._(
      language: language.isEmpty ? null : language,
      title: title.isEmpty ? null : title,
      firstLineNumber: start == null ? 1 : int.parse(start[1]!),
      highlightedLines: parseHighlightedLines(rest, lineCount),
    );
  }

  static final RegExp _title = RegExp(
    r'''(?<=\s|^)title=(?:"([^"]*)"|'([^']*)'|(\S+))''',
  );
  static final RegExp _start = RegExp(r'(?<=\s)start=(\d{1,9})(?=\s|$)');
  static final RegExp _tagEnd = RegExp(r'[\s{]');

  /// The language tag, if any.
  final String? language;

  /// The title or file name, if any.
  final String? title;

  /// The number of the first line.
  final int firstLineNumber;

  /// The 1-based lines to emphasize.
  final Set<int> highlightedLines;
}
