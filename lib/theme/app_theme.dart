import 'package:flutter/material.dart';

class AppTheme {
  static const String fontFamily = 'Shabnam';

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2563EB),
        brightness: Brightness.light,
        fontFamily: fontFamily,
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF3B82F6),
        brightness: Brightness.dark,
        fontFamily: fontFamily,
      );
}