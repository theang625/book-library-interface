import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  AppTypography._();

  static TextTheme textTheme({
    Color textColor = AppColors.text,
    Color secondaryColor = AppColors.textSecondary,
  }) {
    final display = GoogleFonts.plusJakartaSansTextTheme();
    final body = GoogleFonts.interTextTheme();

    return TextTheme(
      // Display / Screen Title: 20sp, Bold (700), line-height 26sp -> 26 / 20 = 1.30
      titleLarge: display.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        color: textColor,
        letterSpacing: -0.3,
      ),
      // Section Header: 16sp, SemiBold (600), line-height 22sp -> 22 / 16 = 1.375
      titleMedium: display.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        color: textColor,
      ),
      // Card Title: 14sp, SemiBold (600), line-height 20sp -> 20 / 14 = 1.43
      titleSmall: display.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: textColor,
      ),
      // Body Text: 14sp, Regular (400), line-height 20sp -> 20 / 14 = 1.43
      bodyMedium: body.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: textColor,
      ),
      // Metadata / Caption: 12sp, Regular (400), line-height 16sp -> 16 / 12 = 1.33
      bodySmall: body.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        color: secondaryColor,
      ),
      // Badge / Barcode Mono: 11sp, Medium (500), JetBrains Mono
      labelSmall: GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 14 / 11,
        color: secondaryColor,
        letterSpacing: 0.4,
      ),
    );
  }

  static TextStyle barcodeMono({
    Color color = AppColors.textSecondary,
    double fontSize = 11,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      height: 14 / 11,
      color: color,
      letterSpacing: 0.4,
    );
  }
}