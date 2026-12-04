import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/atom-one-light.dart';
import 'package:re_highlight/styles/github-dark.dart';
import 'package:re_highlight/styles/github.dart';
import 'package:re_highlight/styles/monokai.dart';
import 'package:re_highlight/styles/tokyo-night-dark.dart';
import 'package:re_highlight/styles/tokyo-night-light.dart';
import 'package:re_highlight/styles/vs2015.dart';

/// Built-in syntax highlighting themes and theme resolution helpers.
///
/// Each theme is a `Map<String, TextStyle>` compatible with `re_highlight`'s
/// `TextSpanRenderer`, where `'root'` defines the base foreground `color` and
/// `backgroundColor`.
///
/// ```dart
/// final config = CodeBlockConfig(
///   theme: CodeBlockThemes.atomOneDark,
/// );
/// ```
abstract final class CodeBlockThemes {
  /// GitHub light theme.
  static const Map<String, TextStyle> github = githubTheme;

  /// GitHub dark theme.
  static const Map<String, TextStyle> githubDark = githubDarkTheme;

  /// Atom One Dark theme.
  static const Map<String, TextStyle> atomOneDark = atomOneDarkTheme;

  /// Atom One Light theme.
  static const Map<String, TextStyle> atomOneLight = atomOneLightTheme;

  /// Monokai dark theme.
  static const Map<String, TextStyle> monokai = monokaiTheme;

  /// Visual Studio 2015 dark theme.
  static const Map<String, TextStyle> vs2015 = vs2015Theme;

  /// Tokyo Night Dark theme.
  static const Map<String, TextStyle> tokyoNightDark = tokyoNightDarkTheme;

  /// Tokyo Night Light theme.
  static const Map<String, TextStyle> tokyoNightLight = tokyoNightLightTheme;

  /// All built-in themes keyed by their canonical kebab-case name.
  static const Map<String, Map<String, TextStyle>> builtIn =
      <String, Map<String, TextStyle>>{
        'github': github,
        'github-dark': githubDark,
        'atom-one-dark': atomOneDark,
        'atom-one-light': atomOneLight,
        'monokai': monokai,
        'vs2015': vs2015,
        'tokyo-night-dark': tokyoNightDark,
        'tokyo-night-light': tokyoNightLight,
      };

  /// Returns a built-in theme by [name] (case-insensitive), or `null` if not
  /// found.
  static Map<String, TextStyle>? byName(String name) {
    return builtIn[name.trim().toLowerCase()];
  }

  /// Resolves the effective theme from an optional [customTheme] and
  /// [brightness].
  ///
  /// When [customTheme] is `null`, returns [githubDark] for [Brightness.dark]
  /// and [github] for [Brightness.light].
  static Map<String, TextStyle> resolve({
    Map<String, TextStyle>? customTheme,
    Brightness brightness = Brightness.light,
  }) {
    if (customTheme != null) {
      return customTheme;
    }
    return brightness == Brightness.dark ? githubDark : github;
  }

  /// Returns `true` if [color] has low relative luminance and is considered dark.
  static bool isDarkBackground(Color color) {
    return color.computeLuminance() < 0.5;
  }
}
