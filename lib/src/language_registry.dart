import 'package:flutter/painting.dart';
import 'package:re_highlight/languages/all.dart';
import 'package:re_highlight/languages/bash.dart';
import 'package:re_highlight/languages/c.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/csharp.dart';
import 'package:re_highlight/languages/css.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/languages/diff.dart';
import 'package:re_highlight/languages/dockerfile.dart';
import 'package:re_highlight/languages/go.dart';
import 'package:re_highlight/languages/ini.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/kotlin.dart';
import 'package:re_highlight/languages/makefile.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/php.dart';
import 'package:re_highlight/languages/plaintext.dart';
import 'package:re_highlight/languages/powershell.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/ruby.dart';
import 'package:re_highlight/languages/rust.dart';
import 'package:re_highlight/languages/scss.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/languages/swift.dart';
import 'package:re_highlight/languages/typescript.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/re_highlight.dart';

import 'source_map.dart';

/// Common alias table mapping shorthand or alternate fence tags to
/// canonical `re_highlight` language identifiers.
const Map<String, String> languageAliases = <String, String>{
  'js': 'javascript',
  'jsx': 'javascript',
  'mjs': 'javascript',
  'cjs': 'javascript',
  'ts': 'typescript',
  'tsx': 'typescript',
  'mts': 'typescript',
  'cts': 'typescript',
  'py': 'python',
  'py3': 'python',
  'python3': 'python',
  'sh': 'bash',
  'shell': 'bash',
  'zsh': 'bash',
  'fish': 'bash',
  'console': 'bash',
  'yml': 'yaml',
  'html': 'xml',
  'htm': 'xml',
  'xhtml': 'xml',
  'svg': 'xml',
  'plist': 'xml',
  'md': 'markdown',
  'mkd': 'markdown',
  'mdown': 'markdown',
  'cs': 'csharp',
  'c#': 'csharp',
  'dotnet': 'csharp',
  'c++': 'cpp',
  'cc': 'cpp',
  'cxx': 'cpp',
  'hpp': 'cpp',
  'hh': 'cpp',
  'hxx': 'cpp',
  'h': 'c',
  'rb': 'ruby',
  'gemspec': 'ruby',
  'podspec': 'ruby',
  'rs': 'rust',
  'golang': 'go',
  'kt': 'kotlin',
  'kts': 'kotlin',
  'docker': 'dockerfile',
  'make': 'makefile',
  'mk': 'makefile',
  'ps': 'powershell',
  'ps1': 'powershell',
  'pwsh': 'powershell',
  'patch': 'diff',
  'toml': 'ini',
  'jsonc': 'json',
  'json5': 'json',
  'psql': 'sql',
  'postgres': 'sql',
  'postgresql': 'sql',
  'sqlite': 'sql',
  'mysql': 'sql',
  'objc': 'objectivec',
  'objective-c': 'objectivec',
  'gql': 'graphql',
  'hs': 'haskell',
  'ex': 'elixir',
  'exs': 'elixir',
  'clj': 'clojure',
  'proto': 'protobuf',
  'text': 'plaintext',
  'txt': 'plaintext',
  'plain': 'plaintext',
  'none': 'plaintext',
};

/// Default ~28 popular languages registered on the cached common highlighter.
final Map<String, Mode> _commonLanguages = <String, Mode>{
  'bash': langBash,
  'c': langC,
  'cpp': langCpp,
  'csharp': langCsharp,
  'css': langCss,
  'dart': langDart,
  'diff': langDiff,
  'dockerfile': langDockerfile,
  'go': langGo,
  'ini': langIni,
  'java': langJava,
  'javascript': langJavascript,
  'json': langJson,
  'kotlin': langKotlin,
  'makefile': langMakefile,
  'markdown': langMarkdown,
  'php': langPhp,
  'plaintext': langPlaintext,
  'powershell': langPowershell,
  'python': langPython,
  'ruby': langRuby,
  'rust': langRust,
  'scss': langScss,
  'sql': langSql,
  'swift': langSwift,
  'typescript': langTypescript,
  'xml': langXml,
  'yaml': langYaml,
};

Highlight? _cachedCommonHighlight;
Highlight? _cachedAllHighlight;

/// Returns the lazily initialized, cached [Highlight] instance.
///
/// When [allLanguages] is `false` (default), only the common language subset
/// is registered. When `true`, all languages from `re_highlight` are
/// registered on a separate cached instance.
Highlight getCachedHighlight({bool allLanguages = false}) {
  if (allLanguages) {
    return _cachedAllHighlight ??= Highlight()
      ..registerLanguages(builtinAllLanguages);
  }
  return _cachedCommonHighlight ??= Highlight()
    ..registerLanguages(_commonLanguages);
}

/// Normalizes a raw language tag (such as `'JS'`, `'language-py'`, or `'sh'`)
/// into a canonical `re_highlight` language identifier.
///
/// Returns `null` if [rawLanguage] is `null` or whitespace-only.
String? resolveLanguageAlias(String? rawLanguage) {
  if (rawLanguage == null) {
    return null;
  }
  var normalized = rawLanguage.trim().toLowerCase();
  if (normalized.isEmpty) {
    return null;
  }
  if (normalized.startsWith('language-')) {
    normalized = normalized.substring('language-'.length).trim();
  }
  if (normalized.isEmpty) {
    return null;
  }
  return languageAliases[normalized] ?? normalized;
}

/// Whether [highlightCode] knows [rawLanguage].
bool canHighlight(String? rawLanguage, {required bool allLanguages}) {
  final canonical = resolveLanguageAlias(rawLanguage);
  return canonical != null &&
      canonical != 'plaintext' &&
      getCachedHighlight(allLanguages: allLanguages).getLanguage(canonical) !=
          null;
}

/// Result of syntax highlighting a code snippet.
class HighlightedCodeResult {
  /// Creates a [HighlightedCodeResult].
  const HighlightedCodeResult({
    required this.span,
    required this.resolvedLanguage,
    required this.isHighlighted,
  });

  /// The rendered [TextSpan] tree ready for `Text.rich`.
  final TextSpan span;

  /// The canonical language identifier used, or `null` for plain text.
  final String? resolvedLanguage;

  /// Whether syntax rules were applied (`false` for plain text fallback).
  final bool isHighlighted;
}

/// Highlights [code] using [rawLanguage], [theme], and [baseStyle].
///
/// Falls back cleanly to plain text without throwing when [rawLanguage] is
/// `null`, empty, or unknown.
HighlightedCodeResult highlightCode({
  required String code,
  required String? rawLanguage,
  required Map<String, TextStyle> theme,
  required TextStyle baseStyle,
  bool allLanguages = false,
}) {
  final canonical = resolveLanguageAlias(rawLanguage);
  if (canonical == null || canonical == 'plaintext' || code.isEmpty) {
    return HighlightedCodeResult(
      span: TextSpan(text: code, style: baseStyle),
      resolvedLanguage: canonical,
      isHighlighted: false,
    );
  }

  final highlighter = getCachedHighlight(allLanguages: allLanguages);
  if (highlighter.getLanguage(canonical) == null) {
    return HighlightedCodeResult(
      span: TextSpan(text: code, style: baseStyle),
      resolvedLanguage: null,
      isHighlighted: false,
    );
  }

  try {
    final sourceMap = SourceMap(code);
    final result = highlighter.highlight(
      code: sourceMap.shortened,
      language: canonical,
    );
    final renderer = _FastTextSpanRenderer(
      sourceMap,
      baseStyle,
      canonical == 'diff' ? _withoutDiffBackgrounds(theme) : theme,
    );
    result.render(renderer);
    final rendered = renderer.finish();
    if (rendered == null) {
      return HighlightedCodeResult(
        span: TextSpan(text: code, style: baseStyle),
        resolvedLanguage: canonical,
        isHighlighted: false,
      );
    }
    return HighlightedCodeResult(
      span: rendered,
      resolvedLanguage: canonical,
      isHighlighted: true,
    );
  } catch (_) {
    return HighlightedCodeResult(
      span: TextSpan(text: code, style: baseStyle),
      resolvedLanguage: null,
      isHighlighted: false,
    );
  }
}

/// Diff lines get a full-width background from the widget, so the one behind
/// their text would only show as a second, uneven layer.
Map<String, TextStyle> _withoutDiffBackgrounds(Map<String, TextStyle> theme) {
  return <String, TextStyle>{
    ...theme,
    for (final scope in const <String>['addition', 'deletion'])
      if (theme[scope] case final style?)
        scope: style.copyWith(backgroundColor: const Color(0x00000000)),
  };
}

/// Linear-time [HighlightRenderer] that builds flattened, coalesced [TextSpan]
/// trees using mutable child lists per stack frame.
class _FastTextSpanRenderer implements HighlightRenderer {
  _FastTextSpanRenderer(this._source, this._base, this._theme);

  final SourceMap _source;
  final TextStyle _base;
  final Map<String, TextStyle> _theme;
  final Map<String, TextStyle> _scopeStyleCache = <String, TextStyle>{};
  final List<_SpanFrame> _stack = <_SpanFrame>[];
  final List<TextSpan> _results = <TextSpan>[];

  @override
  void openNode(DataNode node) {
    _stack.add(_SpanFrame(node.scope));
  }

  @override
  void addText(String rendered) {
    if (rendered.isEmpty) {
      return;
    }
    final text = _source.take(rendered);
    if (text.isEmpty) {
      return;
    }
    if (_stack.isEmpty) {
      _appendCoalesced(_results, text, _base);
      return;
    }
    final scope = _stack.last.scope;
    final style = scope != null ? _resolveScopeStyle(scope) : _base;
    _appendCoalesced(_stack.last.children, text, style);
  }

  TextStyle _resolveScopeStyle(String scope) {
    final cached = _scopeStyleCache[scope];
    if (cached != null) {
      return cached;
    }
    var resolved = _theme[scope];
    if (resolved == null) {
      // Handle highlight.js CSS-escaped theme keys (e.g. 'title.function_' or
      // 'title.class_.inherited__') and fall back up dot-separated scopes.
      var candidate = scope;
      while (resolved == null) {
        resolved =
            _theme[candidate] ??
            _theme['${candidate}_'] ??
            _theme['${candidate.replaceAll('.', '_.')}_'] ??
            _theme['${candidate.replaceAll('.', '_.')}__'];
        if (resolved != null) {
          break;
        }
        final dotIndex = candidate.lastIndexOf('.');
        if (dotIndex <= 0) {
          break;
        }
        candidate = candidate.substring(0, dotIndex);
      }
    }
    final result = resolved ?? _base;
    _scopeStyleCache[scope] = result;
    return result;
  }

  @override
  void closeNode(DataNode node) {
    final frame = _stack.removeLast();
    if (frame.children.isEmpty) {
      return;
    }
    final target = _stack.isNotEmpty ? _stack.last.children : _results;
    for (final child in frame.children) {
      final text = child.text;
      if (text != null && (child.children == null || child.children!.isEmpty)) {
        _appendCoalesced(target, text, child.style ?? _base);
      } else {
        target.add(child);
      }
    }
  }

  void _appendCoalesced(List<TextSpan> target, String text, TextStyle style) {
    if (target.isNotEmpty) {
      final last = target.last;
      if (last.text != null &&
          (last.children == null || last.children!.isEmpty) &&
          last.style == style) {
        target[target.length - 1] = TextSpan(
          text: '${last.text!}$text',
          style: style,
        );
        return;
      }
    }
    target.add(TextSpan(text: text, style: style));
  }

  TextSpan? finish() {
    final rest = _source.rest();
    if (rest.isNotEmpty) {
      _appendCoalesced(_results, rest, _base);
    }
    if (_results.isEmpty) {
      return null;
    }
    if (_results.length == 1) {
      return _results.first;
    }
    return TextSpan(children: _results, style: _base);
  }
}

class _SpanFrame {
  _SpanFrame(this.scope);

  final String? scope;
  final List<TextSpan> children = <TextSpan>[];
}
