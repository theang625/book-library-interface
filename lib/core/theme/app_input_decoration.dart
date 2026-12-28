import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Colors come from the theme, so fields work in light and dark mode.
InputDecoration appInputDecoration({
  required String hintText,
  required IconData prefixIcon,
  bool hasError = false,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hintText,
    prefixIcon: Icon(prefixIcon, size: 20),
    suffixIcon: suffixIcon,
    enabledBorder: hasError
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.error, width: 1.2),
          )
        : null,
  );
}
