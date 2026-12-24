import 'package:flutter/widgets.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

import 'code_block_config.dart';
import 'highlighted_code.dart';
import 'line_utils.dart';

/// Factory for `flutter_markdown_plus` element builders that render fenced
/// code blocks using [HighlightedCode].
///
/// Pass [MarkdownCodeBlocks.builders] directly to `Markdown` or
/// `MarkdownBody`:
///
/// ```dart
/// MarkdownBody(
///   data: '```dart\nvoid main() {}\n```',
///   builders: MarkdownCodeBlocks.builders(
///     const CodeBlockConfig(showLineNumbers: true),
///   ),
/// )
/// ```
abstract final class MarkdownCodeBlocks {
  /// Returns a `Map<String, MarkdownElementBuilder>` keyed on `'pre'` so that
  /// fenced and indented code blocks receive syntax highlighting, a language
  /// header, and a copy button, while inline `` `code` `` remains untouched.
  static Map<String, MarkdownElementBuilder> builders([
    CodeBlockConfig config = const CodeBlockConfig(),
  ]) {
    return <String, MarkdownElementBuilder>{
      'pre': _CodeBlockElementBuilder(config),
    };
  }
}

class _CodeBlockElementBuilder extends MarkdownElementBuilder {
  _CodeBlockElementBuilder(this.config);

  final CodeBlockConfig config;

  @override
  bool isBlockElement() => true;

  @override
  Widget? visitText(md.Text text, TextStyle? preferredStyle) {
    // Returning null prevents flutter_markdown_plus from emitting an unused
    // inline text widget inside the `pre` element before `visitElementAfterWithContext`.
    return null;
  }

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final codeElement = _findCodeElement(element);
    final rawCode = codeElement?.textContent ?? element.textContent;
    final cleanCode = stripTrailingParserNewline(rawCode);
    // The parser splits the info string at the first space, so both
    // `dart {1,3}` and `dart{1, 3}` need the two parts put back together.
    final languageTag = _extractLanguage(codeElement ?? element);
    final metadata = element.attributes['data-metadata'];
    final info = '${languageTag ?? ''} ${metadata ?? ''}';
    final language = languageTag?.split('{').first;

    return HighlightedCode(
      code: cleanCode,
      language: language,
      highlightedLines: parseHighlightedLines(
        info,
        '\n'.allMatches(cleanCode).length + 1,
      ),
      config: config,
    );
  }

  md.Element? _findCodeElement(md.Element preElement) {
    final children = preElement.children;
    if (children == null) {
      return null;
    }
    for (final child in children) {
      if (child is md.Element && child.tag == 'code') {
        return child;
      }
    }
    return null;
  }

  String? _extractLanguage(md.Element element) {
    final classAttr = element.attributes['class'];
    if (classAttr == null || classAttr.trim().isEmpty) {
      return null;
    }
    for (final token in classAttr.split(RegExp(r'\s+'))) {
      if (token.startsWith('language-') && token.length > 'language-'.length) {
        return token.substring('language-'.length);
      }
    }
    return null;
  }
}
