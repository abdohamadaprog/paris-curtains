import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// لوحة جزء الأدمن الموحّدة مع بقية التطبيق (نافي/دهب فاخر).
///
/// كل شاشات الأدمن تقرأ من هنا بدل AppPalette، عشان لو حبّينا نعدّل
/// الثيم نعدّل مكان واحد. الألوان بتتبع الوضع الداكن/الفاتح زي باقي
/// الصفحات، واللمسات الملونة (سماوي/بنفسجي/أخضر) لسه موجودة كأكسنت.
abstract final class AdminLux {
  static bool get isDark => AppPalette.isDark;

  // --- الأسطح ---
  static Color get bg => isDark ? const Color(0xFF080D18) : AppPalette.bg;
  static Color get panel => isDark ? const Color(0xFF121B2E) : AppPalette.panel;
  static Color get panel2 =>
      isDark ? const Color(0xFF18233A) : AppPalette.panel2;
  static Color get line => isDark ? const Color(0x3DD8AE65) : AppPalette.line;

  // --- النصوص ---
  static Color get text => isDark ? const Color(0xFFF7F4EE) : AppPalette.text;
  static Color get muted => isDark ? const Color(0xFF858A98) : AppPalette.muted;
  static Color get textSoft =>
      isDark ? const Color(0xFFB9BAC3) : AppPalette.textSoft;
  static const Color onAccent = Colors.white;

  // --- الهوية والأكسنت ---
  static Color get gold => isDark ? const Color(0xFFD8AE65) : AppPalette.gold;
  static Color get goldLight =>
      isDark ? const Color(0xFFEBC98E) : AppPalette.goldLight;
  static Color get sky => isDark ? const Color(0xFF7FA9D8) : AppPalette.sky;
  static Color get violet =>
      isDark ? const Color(0xFFA78BFA) : AppPalette.violet;
  static Color get green => isDark ? const Color(0xFF10B981) : AppPalette.green;
  static Color get red => isDark ? const Color(0xFFE57373) : AppPalette.red;
  static Color get orange =>
      isDark ? const Color(0xFFF59E0B) : AppPalette.orange;
  static Color get amberSoft =>
      isDark ? const Color(0xFFFFE082) : AppPalette.amberSoft;
}
