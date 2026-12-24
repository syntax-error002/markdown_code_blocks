import 'package:flutter/widgets.dart';

import 'code_block_labels.dart';

/// Data passed to [CodeBlockConfig.headerBuilder] when building a custom
/// code block header.
@immutable
class CodeBlockHeaderData {
  /// Creates [CodeBlockHeaderData].
  const CodeBlockHeaderData({
    required this.language,
    required this.code,
    required this.isCopied,
    required this.onCopy,
    required this.theme,
    this.title,
  });

  /// The language label from the code block (or `null` if unspecified).
  final String? language;

  /// The raw code content of the block.
  final String code;

  /// Whether the block is currently in the post-copy feedback state.
  final bool isCopied;

  /// Callback that copies [code] to the clipboard and triggers feedback.
  final VoidCallback onCopy;

  /// The resolved syntax theme map for this code block.
  final Map<String, TextStyle> theme;

  /// The title of the block, usually a file name.
  final String? title;
}

/// Signature for building a custom header widget for a code block.
typedef CodeBlockHeaderBuilder =
    Widget Function(BuildContext context, CodeBlockHeaderData data);

/// Builds extra widgets for the default header, placed before the copy button.
typedef CodeBlockActionsBuilder =
    List<Widget> Function(BuildContext context, CodeBlockHeaderData data);

/// Configuration options for rendering fenced code blocks and [HighlightedCode].
///
/// ```dart
/// const config = CodeBlockConfig(
///   showLanguageLabel: true,
///   showCopyButton: true,
///   showLineNumbers: true,
///   wrapLines: false,
///   theme: CodeBlockThemes.atomOneDark,
/// );
/// ```
@immutable
class CodeBlockConfig {
  /// Creates a [CodeBlockConfig].
  const CodeBlockConfig({
    this.showLanguageLabel = true,
    this.showCopyButton = true,
    this.showLineNumbers = false,
    this.wrapLines = false,
    this.theme,
    this.textStyle,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.copiedDuration = const Duration(seconds: 2),
    this.onCopied,
    this.headerBuilder,
    this.headerActions,
    this.collapsedLines,
    this.allLanguages = false,
    this.labels = const CodeBlockLabels(),
  }) : assert(collapsedLines == null || collapsedLines > 0);

  /// Whether to show the language label in the header bar when a language is
  /// specified. Defaults to `true`.
  final bool showLanguageLabel;

  /// Whether to show the copy-to-clipboard button in the header bar.
  /// Defaults to `true`.
  final bool showCopyButton;

  /// Whether to show 1-based line numbers in a gutter on the left.
  /// Defaults to `false`.
  final bool showLineNumbers;

  /// Whether long lines wrap instead of scrolling horizontally.
  /// Defaults to `false` (horizontal scroll).
  final bool wrapLines;

  /// Optional syntax theme map (such as [CodeBlockThemes.githubDark] or a
  /// custom `Map<String, TextStyle>`).
  ///
  /// When `null`, the package automatically picks [CodeBlockThemes.github] for
  /// light apps or [CodeBlockThemes.githubDark] for dark apps.
  final Map<String, TextStyle>? theme;

  /// Base text style applied to the code and line numbers.
  ///
  /// Merged with the theme's `'root'` foreground color. When `null`, a
  /// readable monospace style (`13.5` logical pixels, `1.5` line height) is
  /// used.
  final TextStyle? textStyle;

  /// Inner padding around the code content. Defaults to `EdgeInsets.all(16)`.
  final EdgeInsetsGeometry padding;

  /// Outer border radius of the code block container.
  /// Defaults to `BorderRadius.all(Radius.circular(8))`.
  final BorderRadiusGeometry borderRadius;

  /// How long the `"Copied"` visual feedback stays visible after copying.
  /// Defaults to 2 seconds.
  final Duration copiedDuration;

  /// Optional callback invoked with the copied code text when the copy button
  /// is activated.
  final ValueChanged<String>? onCopied;

  /// Optional builder that overrides the default header bar.
  final CodeBlockHeaderBuilder? headerBuilder;

  /// Adds widgets, such as a run or save button, to the default header.
  ///
  /// Ignored when [headerBuilder] is set.
  final CodeBlockActionsBuilder? headerActions;

  /// Shortens blocks with more lines than this and adds a button that shows
  /// the rest. The copy button always copies everything.
  ///
  /// Defaults to `null`, which never shortens.
  final int? collapsedLines;

  /// Whether to register all ~190 `re_highlight` languages instead of the
  /// default ~28 common languages. Defaults to `false`.
  final bool allLanguages;

  /// Button and screen-reader texts. Defaults to English.
  final CodeBlockLabels labels;

  /// Returns a copy of this config with the specified fields replaced.
  CodeBlockConfig copyWith({
    bool? showLanguageLabel,
    bool? showCopyButton,
    bool? showLineNumbers,
    bool? wrapLines,
    Map<String, TextStyle>? theme,
    bool clearTheme = false,
    TextStyle? textStyle,
    bool clearTextStyle = false,
    EdgeInsetsGeometry? padding,
    BorderRadiusGeometry? borderRadius,
    Duration? copiedDuration,
    ValueChanged<String>? onCopied,
    bool clearOnCopied = false,
    CodeBlockHeaderBuilder? headerBuilder,
    bool clearHeaderBuilder = false,
    CodeBlockActionsBuilder? headerActions,
    bool clearHeaderActions = false,
    int? collapsedLines,
    bool clearCollapsedLines = false,
    bool? allLanguages,
    CodeBlockLabels? labels,
  }) {
    return CodeBlockConfig(
      showLanguageLabel: showLanguageLabel ?? this.showLanguageLabel,
      showCopyButton: showCopyButton ?? this.showCopyButton,
      showLineNumbers: showLineNumbers ?? this.showLineNumbers,
      wrapLines: wrapLines ?? this.wrapLines,
      theme: clearTheme ? null : (theme ?? this.theme),
      textStyle: clearTextStyle ? null : (textStyle ?? this.textStyle),
      padding: padding ?? this.padding,
      borderRadius: borderRadius ?? this.borderRadius,
      copiedDuration: copiedDuration ?? this.copiedDuration,
      onCopied: clearOnCopied ? null : (onCopied ?? this.onCopied),
      headerBuilder: clearHeaderBuilder
          ? null
          : (headerBuilder ?? this.headerBuilder),
      headerActions: clearHeaderActions
          ? null
          : (headerActions ?? this.headerActions),
      collapsedLines: clearCollapsedLines
          ? null
          : (collapsedLines ?? this.collapsedLines),
      allLanguages: allLanguages ?? this.allLanguages,
      labels: labels ?? this.labels,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CodeBlockConfig &&
        other.showLanguageLabel == showLanguageLabel &&
        other.showCopyButton == showCopyButton &&
        other.showLineNumbers == showLineNumbers &&
        other.wrapLines == wrapLines &&
        other.theme == theme &&
        other.textStyle == textStyle &&
        other.padding == padding &&
        other.borderRadius == borderRadius &&
        other.copiedDuration == copiedDuration &&
        other.onCopied == onCopied &&
        other.headerBuilder == headerBuilder &&
        other.headerActions == headerActions &&
        other.collapsedLines == collapsedLines &&
        other.allLanguages == allLanguages &&
        other.labels == labels;
  }

  @override
  int get hashCode => Object.hash(
    showLanguageLabel,
    showCopyButton,
    showLineNumbers,
    wrapLines,
    theme,
    textStyle,
    padding,
    borderRadius,
    copiedDuration,
    onCopied,
    headerBuilder,
    headerActions,
    collapsedLines,
    allLanguages,
    labels,
  );
}
