import 'package:flutter/material.dart';

class AppColors {
  AppColors._(); // Private constructor to prevent instantiation

  // Brand and navigation
  static const Color primary = Color(0xFF3F51B5);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primarySoft = Color(0xFFDEE0FF);
  static const Color onPrimarySoft = Color(0xFF00105C);

  // Backgrounds and surfaces
  static const Color background = Color(0xFFF7F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(
    0xFFEFEDF6,
  ); // Assistant bubbles, loan tabs
  static const Color progressTrack = Color(0xFFE9E7F0);

  // Text, icons, and borders
  static const Color text = Color(0xFF1A1B22);
  static const Color textSecondary = Color(0xFF454652);
  static const Color border = Color(0xFFC5C5D4);

  // Category chips and AI badge
  static const Color accentSoft = Color(0xFF8DF5E4);
  static const Color onAccentSoft = Color(0xFF00201C);

  // Availability and loan status
  static const Color success = Color(0xFF2E7D32);
  static const Color successSoft = Color(0xFFC8FFBF);
  static const Color onSuccessSoft = Color(0xFF002204);
  static const Color infoSoft = Color(0xFFD6E3FF);
  static const Color onInfoSoft = Color(0xFF001B3D);

  // Errors, unavailable books, and overdue loans
  static const Color error = Color(0xFFC62828);
  static const Color errorSoft = Color(0xFFFFDAD6);
  static const Color onErrorSoft = Color(0xFF93000E);

  // Translucent colors
  static const Color headerTranslucent = Color.fromRGBO(247, 248, 252, 0.95);
  static const Color coverBackground = Color.fromRGBO(222, 224, 255, 0.50);
  static const Color borderSubtle = Color.fromRGBO(197, 197, 212, 0.50);
  static const Color borderFaint = Color.fromRGBO(197, 197, 212, 0.40);
  static const Color errorBorderSoft = Color.fromRGBO(198, 40, 40, 0.20);
  static const Color placeholder = Color.fromRGBO(69, 70, 82, 0.60);
  static const Color placeholderStrong = Color.fromRGBO(69, 70, 82, 0.70);
  static const Color typingDotStrong = Color.fromRGBO(69, 70, 82, 0.60);
  static const Color typingDotMedium = Color.fromRGBO(69, 70, 82, 0.45);
  static const Color typingDotLight = Color.fromRGBO(69, 70, 82, 0.30);
}
