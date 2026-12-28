import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Modern Deep Indigo / Navy & Soft Blue + Teal/Purple Accents
  static const Color primary = Color(0xFF1E3A8A); // Deep Indigo Navy
  static const Color primaryLight = Color(0xFF3B82F6); // Soft Vibrant Blue
  static const Color primarySoft = Color(0xFFE0E7FF); // Soft Indigo Tint
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimarySoft = Color(0xFF1E1B4B);

  static const Color secondary = Color(0xFF0D9488); // Modern Teal
  static const Color accentSoft = Color(0xFFCCFBF1);
  static const Color onAccentSoft = Color(0xFF134E4A);

  static const Color aiAccent = Color(0xFF7C3AED); // Royal Violet
  static const Color aiAccentSoft = Color(0xFFF3E8FF);

  // Light Mode Surfaces & Borders
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  // Light Mode Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color text = textPrimary;
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic Status Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color onSuccessSoft = Color(0xFF14532D);
  static const Color infoSoft = Color(0xFFDBEAFE);
  static const Color onInfoSoft = Color(0xFF1E3A8A);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color onErrorSoft = Color(0xFF7F1D1D);

  static const Color progressTrack = Color(0xFFE2E8F0);
  static const Color headerTranslucent = Color.fromRGBO(248, 250, 252, 0.95);
  static const Color coverBackground = Color.fromRGBO(224, 231, 255, 0.55);
  static const Color borderSubtle = Color.fromRGBO(226, 232, 240, 0.70);
  static const Color borderFaint = Color.fromRGBO(226, 232, 240, 0.55);
  static const Color errorBorderSoft = Color.fromRGBO(220, 38, 38, 0.24);
  static const Color placeholder = Color.fromRGBO(71, 85, 105, 0.60);
  static const Color placeholderStrong = Color.fromRGBO(71, 85, 105, 0.72);
  static const Color typingDotStrong = Color.fromRGBO(71, 85, 105, 0.60);
  static const Color typingDotMedium = Color.fromRGBO(71, 85, 105, 0.45);
  static const Color typingDotLight = Color.fromRGBO(71, 85, 105, 0.30);

  // Dark Mode Palette (Deep Slate Navy)
  static const Color darkPrimary = Color(0xFF93C5FD);
  static const Color darkOnPrimary = Color(0xFF0F172A);
  static const Color darkPrimaryContainer = Color(0xFF1E3A8A);
  static const Color darkSecondary = Color(0xFF2DD4BF);
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF151E32);
  static const Color darkSurfaceMuted = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF28354D);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
}
