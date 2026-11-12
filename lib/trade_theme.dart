import 'package:flutter/material.dart';

ThemeData tradeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final paper = dark ? const Color(0xff211813) : const Color(0xfff4e9d8);
  final panel = dark ? const Color(0xff39271d) : const Color(0xffe8d7bd);
  final ink = dark ? const Color(0xfff5e4c6) : const Color(0xff2f241c);
  final mutedInk = dark ? const Color(0xffd4b995) : const Color(0xff5e4c3d);
  final line = dark ? const Color(0xffa68259) : const Color(0xff8b6b47);
  final brass = dark ? const Color(0xffe0b77b) : const Color(0xff73502d);
  final accent = dark ? brass : const Color(0xff216661);
  final sheet = dark ? const Color(0xff302118) : const Color(0xfffcf2df);
  final corners = BorderRadius.circular(5);
  final outline = OutlineInputBorder(
    borderRadius: corners,
    borderSide: BorderSide(color: line),
  );
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        surface: paper,
        surfaceContainer: panel,
        surfaceContainerLow: panel,
        surfaceContainerHigh: sheet,
        surfaceContainerHighest: panel,
        onSurface: ink,
        onSurfaceVariant: mutedInk,
        primary: accent,
        tertiary: brass,
        tertiaryContainer: sheet,
        onPrimary: dark ? paper : Colors.white,
        outline: line,
        secondaryContainer: dark
            ? const Color(0xff503226)
            : const Color(0xffdfdfc7),
        onSecondaryContainer: ink,
      );
  final base = ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    dividerColor: line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: sheet,
      enabledBorder: outline,
      border: outline,
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withAlpha(90),
      selectionHandleColor: accent,
    ),
    cardTheme: CardThemeData(
      color: sheet,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(color: brass.withAlpha(130)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(color: brass),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: panel,
      foregroundColor: ink,
      titleTextStyle: TextStyle(
        fontFamily: 'Asul',
        fontWeight: FontWeight.w700,
        fontSize: 22,
        color: ink,
      ),
    ),
  );
  TextStyle? heading(TextStyle? style) =>
      style?.copyWith(fontFamily: 'Asul', fontWeight: FontWeight.w700);
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineSmall: heading(base.textTheme.headlineSmall),
      headlineMedium: heading(base.textTheme.headlineMedium),
      titleLarge: heading(base.textTheme.titleLarge),
    ),
  );
}
