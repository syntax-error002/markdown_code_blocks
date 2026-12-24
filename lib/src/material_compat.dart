// `flutter_markdown_plus` still builds on `package:flutter/material.dart`, so
// this package does too: importing `material_ui` here would require Flutter
// 3.47+ and throw in every app that has not migrated yet. This file is the
// single place that depends on the legacy libraries.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show DefaultCupertinoLocalizations;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

// ignore: deprecated_member_use
export 'package:flutter/material.dart';

/// Resolves whether the surrounding app is light or dark.
///
/// Uses the nearest `package:flutter/material.dart` [Theme] when there is one.
/// Apps built on `material_ui`, Cupertino, or plain widgets have none, so the
/// ambient text color decides instead: light text implies a dark surface.
Brightness ambientBrightness(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<Theme>() != null) {
    return Theme.of(context).brightness;
  }
  final textColor = DefaultTextStyle.of(context).style.color;
  if (textColor != null) {
    return textColor.computeLuminance() > 0.5
        ? Brightness.dark
        : Brightness.light;
  }
  return MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
}

/// Ensures [child] can look up the [MaterialLocalizations] that
/// [SelectionArea] and its toolbar require, adding the English defaults only
/// when the app does not provide them.
class MaterialLocalizationsFallback extends StatelessWidget {
  /// Creates a [MaterialLocalizationsFallback].
  const MaterialLocalizationsFallback({super.key, required this.child});

  /// The subtree that needs localizations.
  final Widget child;

  static const List<LocalizationsDelegate<Object?>> _delegates =
      <LocalizationsDelegate<Object?>>[
        DefaultMaterialLocalizations.delegate,
        DefaultCupertinoLocalizations.delegate,
      ];

  @override
  Widget build(BuildContext context) {
    if (Localizations.maybeLocaleOf(context) == null) {
      return Localizations(
        locale: const Locale('en', 'US'),
        delegates: const <LocalizationsDelegate<Object?>>[
          ..._delegates,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: child,
      );
    }
    final existing = Localizations.of<MaterialLocalizations>(
      context,
      MaterialLocalizations,
    );
    if (existing != null) {
      return child;
    }
    return Localizations.override(
      context: context,
      delegates: _delegates,
      child: child,
    );
  }
}
