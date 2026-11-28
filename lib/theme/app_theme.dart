import 'package:flutter/material.dart';

/// Shared dark neon palette and styling helpers matching the legacy Android UI.
class AppTheme {
  AppTheme._();

  static const Color background = Color(0xFF0A0A1A);
  static const Color card = Color(0xFF1A1A2E);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color cyanBorder = Color(0x3300E5FF);
  static const Color purple = Color(0xFFB388FF);
  static const Color purpleBorder = Color(0x33B388FF);
  static const Color purpleButton = Color(0xFF7C4DFF);
  static const Color crimsonBg = Color(0xFF2D0A0A);
  static const Color crimsonBorder = Color(0xFFFF1744);
  static const Color crimsonText = Color(0xFFFF5252);
  static const Color greenOperational = Color(0xFF388E3C);
  static const Color userBubbleBg = Color(0xFFE3F2FD);
  static const Color userBubbleText = Color(0xFF0D47A1);
  static const Color assistantBubbleText = Color(0xFF212121);
  static const Color subtitleGrey = Color(0xFFB0BEC5);
  static const Color mutedGrey = Color(0xFFCCCCCC);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        onPrimary: background,
        secondary: purple,
        onSecondary: background,
        surface: card,
        onSurface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: card,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        titleTextStyle: const TextStyle(
          color: cyan,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cyanBorder),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: TextStyle(color: Colors.white),
      ),
    );
  }

  static BoxDecoration neonCardDecoration({
    Color backgroundColor = card,
    Color borderColor = cyanBorder,
    double radius = 16,
  }) {
    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 12,
          offset: Offset(0, 6),
        ),
      ],
    );
  }
}
