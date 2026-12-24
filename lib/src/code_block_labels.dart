import 'package:flutter/foundation.dart';

/// The user-visible and screen-reader texts of a code block.
///
/// Defaults to English. Pass translated texts to localize them:
///
/// ```dart
/// const CodeBlockConfig(
///   labels: CodeBlockLabels(
///     copy: 'Copiar código',
///     copied: 'Copiado',
///     codeBlock: 'Bloque de código',
///   ),
/// )
/// ```
@immutable
class CodeBlockLabels {
  /// Creates [CodeBlockLabels].
  const CodeBlockLabels({
    this.copy = 'Copy code',
    this.copied = 'Copied',
    this.codeBlock = 'Code block',
  });

  /// Tooltip and screen-reader label of the copy button.
  final String copy;

  /// Shown on the copy button after copying.
  final String copied;

  /// Screen-reader label of the whole block. The language, when there is one,
  /// is appended after a comma.
  final String codeBlock;

  @override
  bool operator ==(Object other) =>
      other is CodeBlockLabels &&
      other.copy == copy &&
      other.copied == copied &&
      other.codeBlock == codeBlock;

  @override
  int get hashCode => Object.hash(copy, copied, codeBlock);
}
