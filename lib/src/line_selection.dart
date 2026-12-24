import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Stands in for a blank line so it takes part in text selection: empty
/// paragraphs are not selectable, which would drop blank lines when copying.
/// [LineSelectionContainer] removes it from the copied text.
const String blankLinePlaceholder = '\u200B';

/// Groups paragraphs that each hold one or more whole code lines, so that
/// selecting across them copies the line breaks in between.
///
/// Flutter joins the text of separate paragraphs without any separator.
class LineSelectionContainer extends StatefulWidget {
  /// Creates a [LineSelectionContainer].
  const LineSelectionContainer({super.key, required this.child});

  /// The subtree containing the line paragraphs.
  final Widget child;

  @override
  State<LineSelectionContainer> createState() => _LineSelectionContainerState();
}

class _LineSelectionContainerState extends State<LineSelectionContainer> {
  final _LineSelectionDelegate _delegate = _LineSelectionDelegate();

  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SelectionContainer(delegate: _delegate, child: widget.child);
  }
}

class _LineSelectionDelegate extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final lines = <String>[
      for (final selectable in selectables)
        if (selectable.getSelectedContent() case final content?)
          content.plainText == blankLinePlaceholder ? '' : content.plainText,
    ];
    return lines.isEmpty ? null : SelectedContent(plainText: lines.join('\n'));
  }
}
