import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF0A0E1A);
  static const bgCard = Color(0xFF111827);
  static const bgCardLight = Color(0xFF1A2235);
  static const bgCardBorder = Color(0xFF1E2D40);
  static const primary = Color(0xFF00D4AA);
  static const primaryDark = Color(0xFF00A884);
  static const primaryGlow = Color(0x3300D4AA);
  static const secondary = Color(0xFF6C63FF);
  static const secondaryGlow = Color(0x336C63FF);
  static const danger = Color(0xFFFF4757);
  static const warning = Color(0xFFFFB800);
  static const success = Color(0xFF00D4AA);
  static const info = Color(0xFF3B82F6);
  static const sevLow = Color(0xFF00D4AA);
  static const sevMedium = Color(0xFFFFB800);
  static const sevHigh = Color(0xFFFF4757);
  static const textWhite = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFFE2E8F0);
  static const textSecondary = Color(0xFF8B9EC7);
  static const textMuted = Color(0xFF4A5568);
  // aliases used in some screens
  static const textDark = textWhite;
  static const textLight = textSecondary;

  static Color catColor(String cat) {
    switch (cat) {
      case 'respiratory': return const Color(0xFF3B82F6);
      case 'digestive':   return const Color(0xFF10B981);
      case 'neuro':       return const Color(0xFF8B5CF6);
      case 'cardiac':     return const Color(0xFFEF4444);
      case 'skin':        return const Color(0xFFF59E0B);
      case 'urinary':     return const Color(0xFFEC4899);
      case 'mental':      return const Color(0xFF06B6D4);
      default:            return primary;
    }
  }

  static Color severityColor(String s) {
    switch (s) {
      case 'high':   return sevHigh;
      case 'medium': return sevMedium;
      default:       return sevLow;
    }
  }
}

class AppTheme {
  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.bgCard,
      background: AppColors.bg,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.textWhite,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20, fontWeight: FontWeight.w700,
        color: AppColors.textWhite, letterSpacing: -0.3,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.bg,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.bgCardBorder, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bgCardLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.bgCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.bgCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
  );
}

BoxDecoration glowCard({Color? color, double radius = 20}) => BoxDecoration(
  color: AppColors.bgCard,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: (color ?? AppColors.primary).withOpacity(0.3), width: 1),
  boxShadow: [
    BoxShadow(
      color: (color ?? AppColors.primary).withOpacity(0.08),
      blurRadius: 20, spreadRadius: 0, offset: const Offset(0, 4),
    ),
  ],
);