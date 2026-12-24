import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'code_block_config.dart';
import 'code_block_themes.dart';
import 'language_registry.dart';
import 'line_selection.dart';
import 'line_utils.dart';
import 'material_compat.dart';

/// A standalone widget that renders syntax-highlighted code with an optional
/// language label, copy button, line numbers, and horizontal scrolling or
/// line wrapping.
///
/// Can be used directly anywhere in a Flutter widget tree, or automatically for
/// fenced Markdown code blocks via `MarkdownCodeBlocks.builders`.
///
/// ```dart
/// const HighlightedCode(
///   language: 'dart',
///   code: "void main() => print('Hello, world!');",
///   config: CodeBlockConfig(
///     showLineNumbers: true,
///   ),
/// )
/// ```
class HighlightedCode extends StatefulWidget {
  /// Creates a [HighlightedCode] widget.
  const HighlightedCode({
    super.key,
    required this.code,
    this.language,
    this.config = const CodeBlockConfig(),
  });

  /// The source code text to display and highlight.
  final String code;

  /// Optional language identifier or alias (for example `'dart'`, `'js'`,
  /// `'py'`, or `'sh'`).
  ///
  /// When `null`, empty, or unknown, the widget falls back to plain text
  /// without throwing.
  final String? language;

  /// Visual and behavioral configuration for this code block.
  final CodeBlockConfig config;

  @override
  State<HighlightedCode> createState() => _HighlightedCodeState();
}

class _HighlightedCodeState extends State<HighlightedCode> {
  static const TextStyle _defaultCodeStyle = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: <String>['Consolas', 'Menlo', 'Monaco', 'Courier New'],
    fontSize: 13.5,
    height: 1.5,
  );

  final ScrollController _horizontalController = ScrollController();

  bool _copied = false;
  Timer? _copiedTimer;

  // Cached highlight inputs & outputs to avoid recomputing on unrelated rebuilds.
  String? _lastCode;
  String? _lastLanguage;
  bool? _lastAllLanguages;
  Map<String, TextStyle>? _lastTheme;
  TextStyle? _lastBaseStyle;

  late Map<String, TextStyle> _resolvedTheme;
  late TextStyle _resolvedBaseStyle;
  late Color _backgroundColor;
  late Color _foregroundColor;
  late HighlightedCodeResult _highlightResult;
  late List<String> _lines;
  late String _gutterText;
  List<TextSpan>? _lineSpans;
  List<TextSpan>? _chunkedSpans;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncHighlightCache();
  }

  @override
  void didUpdateWidget(covariant HighlightedCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code && _copied) {
      _copiedTimer?.cancel();
      _copied = false;
    }
    _syncHighlightCache();
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _horizontalController.dispose();
    super.dispose();
  }

  void _syncHighlightCache() {
    final brightness = ambientBrightness(context);
    final theme = CodeBlockThemes.resolve(
      customTheme: widget.config.theme,
      brightness: brightness,
    );
    final rootStyle = theme['root'];
    final backgroundColor =
        rootStyle?.backgroundColor ??
        (brightness == Brightness.dark
            ? const Color(0xFF0D1117)
            : const Color(0xFFF6F8FA));
    final isDarkBg = CodeBlockThemes.isDarkBackground(backgroundColor);
    final foregroundColor =
        rootStyle?.color ??
        (isDarkBg ? const Color(0xFFE6EDF3) : const Color(0xFF24292E));
    final baseStyle = _defaultCodeStyle
        .copyWith(color: foregroundColor)
        .merge(widget.config.textStyle);

    final inputsChanged =
        _lastCode != widget.code ||
        _lastLanguage != widget.language ||
        _lastAllLanguages != widget.config.allLanguages ||
        !identical(_lastTheme, theme) ||
        _lastBaseStyle != baseStyle;

    _resolvedTheme = theme;
    _resolvedBaseStyle = baseStyle;
    _backgroundColor = backgroundColor;
    _foregroundColor = foregroundColor;

    if (inputsChanged) {
      _lastCode = widget.code;
      _lastLanguage = widget.language;
      _lastAllLanguages = widget.config.allLanguages;
      _lastTheme = theme;
      _lastBaseStyle = baseStyle;

      final normalizedCode = normalizeLineEndings(widget.code);
      _highlightResult = highlightCode(
        code: normalizedCode,
        rawLanguage: widget.language,
        theme: theme,
        baseStyle: baseStyle,
        allLanguages: widget.config.allLanguages,
      );
      _lines = splitCodeLines(normalizedCode);
      _gutterText = buildLineNumberGutterText(_lines.length);
      _lineSpans = null;
      _chunkedSpans = null;
    }

    if (widget.config.wrapLines &&
        widget.config.showLineNumbers &&
        _lineSpans == null) {
      _lineSpans = splitTextSpanByLines(_highlightResult.span);
    }
    if (!widget.config.wrapLines &&
        _lines.length > 200 &&
        _chunkedSpans == null) {
      _lineSpans ??= splitTextSpanByLines(_highlightResult.span);
      _chunkedSpans = chunkLineSpans(
        _lineSpans!,
        baseStyle: _resolvedBaseStyle,
      );
    }
  }

  Future<void> _handleCopy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    widget.config.onCopied?.call(widget.code);
    if (!mounted) {
      return;
    }
    _copiedTimer?.cancel();
    setState(() {
      _copied = true;
    });
    _copiedTimer = Timer(widget.config.copiedDuration, () {
      if (mounted) {
        setState(() {
          _copied = false;
        });
      }
    });
  }

  String? get _displayLanguage {
    final raw = widget.language?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = _backgroundColor;
    final foregroundColor = _foregroundColor;
    final isDarkBg = CodeBlockThemes.isDarkBackground(backgroundColor);

    final borderColor = foregroundColor.withValues(
      alpha: isDarkBg ? 0.16 : 0.12,
    );
    final headerBgColor = foregroundColor.withValues(
      alpha: isDarkBg ? 0.05 : 0.04,
    );
    final mutedColor = foregroundColor.withValues(alpha: 0.65);
    final successColor = isDarkBg
        ? const Color(0xFF3FB950)
        : const Color(0xFF1A7F37);

    final displayLang = _displayLanguage;
    final showDefaultHeader =
        (widget.config.showLanguageLabel && displayLang != null) ||
        widget.config.showCopyButton;

    Widget? header;
    if (widget.config.headerBuilder != null) {
      header = widget.config.headerBuilder!(
        context,
        CodeBlockHeaderData(
          language: displayLang,
          code: widget.code,
          isCopied: _copied,
          onCopy: _handleCopy,
          theme: _resolvedTheme,
        ),
      );
    } else if (showDefaultHeader) {
      header = _CodeBlockHeader(
        language: widget.config.showLanguageLabel ? displayLang : null,
        showCopyButton: widget.config.showCopyButton,
        copied: _copied,
        onCopy: _handleCopy,
        backgroundColor: headerBgColor,
        borderColor: borderColor,
        foregroundColor: mutedColor,
        successColor: successColor,
      );
    }

    final resolvedPadding = widget.config.padding.resolve(
      Directionality.of(context),
    );
    final strutStyle = StrutStyle.fromTextStyle(
      _resolvedBaseStyle,
      forceStrutHeight: true,
    );

    final codeBody = _buildCodeBody(
      padding: resolvedPadding,
      strutStyle: strutStyle,
      gutterTextColor: mutedColor,
      gutterBorderColor: borderColor,
    );

    final semanticsLabel = displayLang != null
        ? 'Code block in $displayLang'
        : 'Code block';

    return MaterialLocalizationsFallback(
      child: Semantics(
        explicitChildNodes: true,
        label: semanticsLabel,
        child: _StretchIfBoundedWidth(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: widget.config.borderRadius,
              border: Border.all(color: borderColor),
            ),
            child: ClipRRect(
              borderRadius: widget.config.borderRadius,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (header != null)
                    SelectionContainer.disabled(child: header),
                  SelectionArea(
                    contextMenuBuilder: _buildContextMenu,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: codeBody,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // The toolbar is built in the app's Overlay, outside this widget's
  // localizations, so it needs the same fallback.
  static Widget _buildContextMenu(
    BuildContext context,
    SelectableRegionState selectableRegionState,
  ) {
    return MaterialLocalizationsFallback(
      child: AdaptiveTextSelectionToolbar.selectableRegion(
        selectableRegionState: selectableRegionState,
      ),
    );
  }

  Widget _buildCodeBody({
    required EdgeInsets padding,
    required StrutStyle strutStyle,
    required Color gutterTextColor,
    required Color gutterBorderColor,
  }) {
    final gutterStyle = _resolvedBaseStyle.copyWith(color: gutterTextColor);

    if (widget.config.wrapLines) {
      if (!widget.config.showLineNumbers) {
        return Padding(
          padding: padding,
          child: Text.rich(
            _highlightResult.span,
            softWrap: true,
            strutStyle: strutStyle,
          ),
        );
      }

      final lineSpans =
          _lineSpans ?? splitTextSpanByLines(_highlightResult.span);
      final digits = lineNumberDigits(lineSpans.length);

      return Padding(
        padding: padding,
        child: LineSelectionContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < lineSpans.length; i++)
                _TwoSlotRow(
                  leading: SelectionContainer.disabled(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Text(
                        formatLineNumber(i + 1, digits),
                        style: gutterStyle,
                        strutStyle: strutStyle,
                      ),
                    ),
                  ),
                  trailing: Text.rich(
                    _lines[i].isEmpty
                        ? TextSpan(
                            text: blankLinePlaceholder,
                            style: _resolvedBaseStyle,
                          )
                        : lineSpans[i],
                    softWrap: true,
                    strutStyle: strutStyle,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // Horizontal scrolling (default).
    final Widget codeWidget;
    if (_chunkedSpans != null) {
      codeWidget = LineSelectionContainer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final chunk in _chunkedSpans!)
              Text.rich(chunk, softWrap: false, strutStyle: strutStyle),
          ],
        ),
      );
    } else {
      codeWidget = Text.rich(
        _highlightResult.span,
        softWrap: false,
        strutStyle: strutStyle,
      );
    }

    final codeScrollView = Scrollbar(
      controller: _horizontalController,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        padding: widget.config.showLineNumbers
            ? EdgeInsets.only(
                left: 12,
                right: padding.right,
                top: padding.top,
                bottom: padding.bottom,
              )
            : padding,
        child: codeWidget,
      ),
    );

    if (!widget.config.showLineNumbers) {
      return codeScrollView;
    }

    return _TwoSlotRow(
      leading: SelectionContainer.disabled(
        child: Container(
          padding: EdgeInsets.only(
            left: padding.left,
            right: 12,
            top: padding.top,
            bottom: padding.bottom,
          ),
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: gutterBorderColor)),
          ),
          child: Text(
            _gutterText,
            style: gutterStyle,
            strutStyle: strutStyle,
            textAlign: TextAlign.right,
          ),
        ),
      ),
      trailing: codeScrollView,
    );
  }
}

class _CodeBlockHeader extends StatelessWidget {
  const _CodeBlockHeader({
    required this.language,
    required this.showCopyButton,
    required this.copied,
    required this.onCopy,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.successColor,
  });

  final String? language;
  final bool showCopyButton;
  final bool copied;
  final VoidCallback onCopy;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final Color successColor;

  @override
  Widget build(BuildContext context) {
    final copyColor = copied ? successColor : foregroundColor;
    final copyLabel = copied ? 'Copied' : 'Copy';

    final leading = language != null
        ? Semantics(
            label: 'Code language: $language',
            excludeSemantics: true,
            child: Text(
              language!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
          )
        : const SizedBox.shrink();

    final trailing = showCopyButton
        ? Semantics(
            button: true,
            label: copied
                ? 'Copied code to clipboard'
                : 'Copy code to clipboard',
            child: Tooltip(
              message: copied ? 'Copied' : 'Copy code',
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onCopy,
                  borderRadius: BorderRadius.circular(6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            copied ? Icons.check_rounded : Icons.copy_rounded,
                            size: 16,
                            color: copyColor,
                          ),
                          if (copied) ...<Widget>[
                            const SizedBox(width: 6),
                            Text(
                              copyLabel,
                              style: TextStyle(
                                color: copyColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        : const SizedBox.shrink();

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.only(left: 16, right: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: _TwoSlotRow(
        pinTrailing: true,
        centerVertically: true,
        leading: leading,
        trailing: trailing,
      ),
    );
  }
}

/// Stretches its child to [BoxConstraints.maxWidth] when bounded, while safely
/// shrinking to natural width under unbounded horizontal constraints.
class _StretchIfBoundedWidth extends SingleChildRenderObjectWidget {
  const _StretchIfBoundedWidth({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderStretchIfBoundedWidth();
  }
}

class _RenderStretchIfBoundedWidth extends RenderProxyBox {
  @override
  void performLayout() {
    final childConstraints = constraints.hasBoundedWidth
        ? constraints.tighten(width: constraints.maxWidth)
        : constraints;
    child!.layout(childConstraints, parentUsesSize: true);
    size = child!.size;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final childConstraints = constraints.hasBoundedWidth
        ? constraints.tighten(width: constraints.maxWidth)
        : constraints;
    return child!.getDryLayout(childConstraints);
  }
}

/// Two-child horizontal layout supporting both bounded and unbounded widths.
class _TwoSlotRow extends MultiChildRenderObjectWidget {
  _TwoSlotRow({
    required Widget leading,
    required Widget trailing,
    this.pinTrailing = false,
    this.centerVertically = false,
  }) : super(children: <Widget>[leading, trailing]);

  final bool pinTrailing;
  final bool centerVertically;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderTwoSlotRow(pinTrailing, centerVertically);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderTwoSlotRow renderObject,
  ) {
    renderObject
      ..pinTrailing = pinTrailing
      ..centerVertically = centerVertically;
  }
}

class _TwoSlotRowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderTwoSlotRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TwoSlotRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TwoSlotRowParentData> {
  _RenderTwoSlotRow(this._pinTrailing, this._centerVertically);

  bool _pinTrailing;
  bool get pinTrailing => _pinTrailing;
  set pinTrailing(bool value) {
    if (_pinTrailing == value) {
      return;
    }
    _pinTrailing = value;
    markNeedsLayout();
  }

  bool _centerVertically;
  bool get centerVertically => _centerVertically;
  set centerVertically(bool value) {
    if (_centerVertically == value) {
      return;
    }
    _centerVertically = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TwoSlotRowParentData) {
      child.parentData = _TwoSlotRowParentData();
    }
  }

  @override
  void performLayout() {
    final leading = firstChild!;
    final trailing = lastChild!;
    final hasBoundedWidth = constraints.hasBoundedWidth;
    final maxW = constraints.maxWidth;

    final Size leadingSize;
    final Size trailingSize;

    if (_pinTrailing) {
      trailing.layout(
        BoxConstraints(maxWidth: maxW, maxHeight: constraints.maxHeight),
        parentUsesSize: true,
      );
      trailingSize = trailing.size;
      final remaining = hasBoundedWidth
          ? (maxW - trailingSize.width).clamp(0.0, maxW)
          : maxW;
      leading.layout(
        BoxConstraints(maxWidth: remaining, maxHeight: constraints.maxHeight),
        parentUsesSize: true,
      );
      leadingSize = leading.size;
    } else {
      leading.layout(
        BoxConstraints(maxWidth: maxW, maxHeight: constraints.maxHeight),
        parentUsesSize: true,
      );
      leadingSize = leading.size;
      final remaining = hasBoundedWidth
          ? (maxW - leadingSize.width).clamp(0.0, maxW)
          : maxW;
      trailing.layout(
        BoxConstraints(maxWidth: remaining, maxHeight: constraints.maxHeight),
        parentUsesSize: true,
      );
      trailingSize = trailing.size;
    }

    final totalWidth = hasBoundedWidth
        ? maxW
        : (leadingSize.width + trailingSize.width);
    final totalHeight = leadingSize.height > trailingSize.height
        ? leadingSize.height
        : trailingSize.height;

    size = constraints.constrain(Size(totalWidth, totalHeight));

    final leadingParentData = leading.parentData! as _TwoSlotRowParentData;
    final trailingParentData = trailing.parentData! as _TwoSlotRowParentData;

    final leadingY = _centerVertically
        ? (size.height - leadingSize.height) / 2
        : 0.0;
    final trailingY = _centerVertically
        ? (size.height - trailingSize.height) / 2
        : 0.0;

    leadingParentData.offset = Offset(0, leadingY);
    trailingParentData.offset = Offset(
      _pinTrailing ? (size.width - trailingSize.width) : leadingSize.width,
      trailingY,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final leading = firstChild!;
    final trailing = lastChild!;
    final hasBoundedWidth = constraints.hasBoundedWidth;
    final maxW = constraints.maxWidth;

    final Size leadingSize;
    final Size trailingSize;

    if (_pinTrailing) {
      trailingSize = trailing.getDryLayout(
        BoxConstraints(maxWidth: maxW, maxHeight: constraints.maxHeight),
      );
      final remaining = hasBoundedWidth
          ? (maxW - trailingSize.width).clamp(0.0, maxW)
          : maxW;
      leadingSize = leading.getDryLayout(
        BoxConstraints(maxWidth: remaining, maxHeight: constraints.maxHeight),
      );
    } else {
      leadingSize = leading.getDryLayout(
        BoxConstraints(maxWidth: maxW, maxHeight: constraints.maxHeight),
      );
      final remaining = hasBoundedWidth
          ? (maxW - leadingSize.width).clamp(0.0, maxW)
          : maxW;
      trailingSize = trailing.getDryLayout(
        BoxConstraints(maxWidth: remaining, maxHeight: constraints.maxHeight),
      );
    }

    final totalWidth = hasBoundedWidth
        ? maxW
        : (leadingSize.width + trailingSize.width);
    final totalHeight = leadingSize.height > trailingSize.height
        ? leadingSize.height
        : trailingSize.height;

    return constraints.constrain(Size(totalWidth, totalHeight));
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    return firstChild!.getMinIntrinsicWidth(height) +
        lastChild!.getMinIntrinsicWidth(height);
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    return firstChild!.getMaxIntrinsicWidth(height) +
        lastChild!.getMaxIntrinsicWidth(height);
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final h1 = firstChild!.getMinIntrinsicHeight(width);
    final h2 = lastChild!.getMinIntrinsicHeight(width);
    return h1 > h2 ? h1 : h2;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final h1 = firstChild!.getMaxIntrinsicHeight(width);
    final h2 = lastChild!.getMaxIntrinsicHeight(width);
    return h1 > h2 ? h1 : h2;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }
}
