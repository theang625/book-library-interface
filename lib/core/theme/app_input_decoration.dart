import 'package:flutter/material.dart';

import 'app_colors.dart';

InputDecoration appInputDecoration({
  required String hintText,
  required IconData prefixIcon,
  bool hasError = false,
  Widget? suffixIcon,
}) {
  final borderColor = hasError ? AppColors.error : AppColors.border;

  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );

  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 15),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    prefixIcon: Icon(prefixIcon, size: 20, color: AppColors.textSecondary),
    suffixIcon: suffixIcon,
    enabledBorder: border(borderColor, hasError ? 1.2 : 1),
    focusedBorder: border(hasError ? AppColors.error : AppColors.primary, 1.5),
  );
}
