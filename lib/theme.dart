import 'dart:io';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:material_ui/material_ui.dart';

enum ThemeColorOption {
  crimson(Color.fromARGB(255, 220, 20, 60)),
  orange(Colors.orange),
  chrome(Color.fromARGB(255, 230, 184, 0)),
  grass(Colors.lightGreen),
  teal(Colors.teal),
  cyan(Colors.cyan),
  seaFoam(Color.fromARGB(255, 112, 193, 207)),
  ice(Color.fromARGB(255, 115, 155, 208)),
  blue(Colors.blue),
  indigo(Colors.indigo),
  violet(Colors.deepPurple),
  orchid(Color.fromARGB(255, 218, 112, 214));

  const ThemeColorOption(this.color);

  final Color color;

  String label(Translations t) {
    return switch (this) {
      ThemeColorOption.crimson => t.settings.theme.colors.crimson,
      ThemeColorOption.orange => t.settings.theme.colors.orange,
      ThemeColorOption.chrome => t.settings.theme.colors.chrome,
      ThemeColorOption.grass => t.settings.theme.colors.grass,
      ThemeColorOption.teal => t.settings.theme.colors.teal,
      ThemeColorOption.cyan => t.settings.theme.colors.cyan,
      ThemeColorOption.seaFoam => t.settings.theme.colors.seaFoam,
      ThemeColorOption.ice => t.settings.theme.colors.ice,
      ThemeColorOption.blue => t.settings.theme.colors.blue,
      ThemeColorOption.indigo => t.settings.theme.colors.indigo,
      ThemeColorOption.violet => t.settings.theme.colors.violet,
      ThemeColorOption.orchid => t.settings.theme.colors.orchid,
    };
  }

  static ThemeColorOption? fromColor(Color color) {
    final target = color.toARGB32();
    for (final option in ThemeColorOption.values) {
      if (option.color.toARGB32() == target) {
        return option;
      }
    }
    return null;
  }

  static String formatHex(Color color) {
    final hex = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();
    return '#$hex';
  }
}

class AlistHelperTheme {
  final Color primaryColor;

  const AlistHelperTheme(this.primaryColor);

  ThemeData buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      cardTheme: const CardThemeData(
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
      ),
    );
  }

  static String get monospaceFontFamily {
    if (Platform.isWindows) return 'Cascadia Mono';
    if (Platform.isMacOS) return 'Menlo';
    return 'monospace';
  }

  static const List<String> monospaceFontFamilyFallback = [
    'Cascadia Mono',
    'Consolas',
    'SF Mono',
    'Menlo',
    'DejaVu Sans Mono',
    'Courier New',
    'monospace',
  ];

  static TextStyle monospaceTextStyle({double? fontSize, double? height}) {
    return TextStyle(
      fontFamily: monospaceFontFamily,
      fontFamilyFallback: monospaceFontFamilyFallback,
      fontSize: fontSize,
      height: height,
    );
  }

  ThemeData get lightThemeData => buildTheme(Brightness.light);

  ThemeData get darkThemeData => buildTheme(Brightness.dark);
}
