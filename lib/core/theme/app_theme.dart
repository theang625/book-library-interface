import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
    Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    container: AppColors.primarySoft,
    onContainer: AppColors.onPrimarySoft,
    secondary: AppColors.secondary,
    secondaryContainer: AppColors.accentSoft,
    onSecondaryContainer: AppColors.onAccentSoft,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    border: AppColors.border,
    text: AppColors.text,
    muted: AppColors.textSecondary,
    errorContainer: AppColors.errorSoft,
    onErrorContainer: AppColors.onErrorSoft,
  );

  static ThemeData get dark => _build(
    Brightness.dark,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    container: AppColors.darkPrimaryContainer,
    onContainer: AppColors.darkTextPrimary,
    secondary: AppColors.darkSecondary,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceMuted: AppColors.darkSurfaceMuted,
    border: AppColors.darkBorder,
    text: AppColors.darkTextPrimary,
    muted: AppColors.darkTextSecondary,
  );

  static ThemeData _build(
    Brightness brightness, {
    required Color primary,
    required Color onPrimary,
    required Color container,
    required Color onContainer,
    required Color secondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    required Color background,
    required Color surface,
    required Color surfaceMuted,
    required Color border,
    required Color text,
    required Color muted,
    Color? errorContainer,
    Color? onErrorContainer,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: onPrimary,
          primaryContainer: container,
          onPrimaryContainer: onContainer,
          secondary: secondary,
          secondaryContainer: secondaryContainer,
          onSecondaryContainer: onSecondaryContainer,
          surface: surface,
          surfaceContainerHighest: surfaceMuted,
          onSurface: text,
          onSurfaceVariant: muted,
          outlineVariant: border,
          error: AppColors.error,
          errorContainer: errorContainer,
          onErrorContainer: onErrorContainer,
        );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: text, displayColor: text);
    final buttonText =
        GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: field(border),
        enabledBorder: field(border),
        focusedBorder: field(primary, 2),
        errorBorder: field(AppColors.error),
        focusedErrorBorder: field(AppColors.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          side: BorderSide(color: border),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: surface,
        selectedColor: container,
        side: BorderSide(color: border),
        shape: const StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: surface,
        indicatorColor: container,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? primary : muted,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : muted,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(iconColor: primary),
      dividerTheme: DividerThemeData(color: border, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: buttonShape,
      ),
    );
  }
}
