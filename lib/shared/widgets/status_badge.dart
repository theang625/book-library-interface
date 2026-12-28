import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum BadgeTone { success, warning, error, neutral, ai, info }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.icon,
  });

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final (bg, fg) = switch (tone) {
      BadgeTone.success => isDark
          ? (const Color(0xFF14532D), const Color(0xFF86EFAC))
          : (AppColors.successSoft, AppColors.success),
      BadgeTone.warning => isDark
          ? (const Color(0xFF78350F), const Color(0xFFFCD34D))
          : (AppColors.warningSoft, AppColors.warning),
      BadgeTone.error => isDark
          ? (const Color(0xFF7F1D1D), const Color(0xFFFCA5A5))
          : (AppColors.errorSoft, AppColors.error),
      BadgeTone.ai => isDark
          ? (const Color(0xFF3B1D70), const Color(0xFFD8B4FE))
          : (AppColors.aiAccentSoft, AppColors.aiAccent),
      BadgeTone.info => isDark
          ? (const Color(0xFF1E3A8A), const Color(0xFFBFDBFE))
          : (AppColors.infoSoft, AppColors.primary),
      BadgeTone.neutral => isDark
          ? (AppColors.darkSurfaceMuted, AppColors.darkTextSecondary)
          : (AppColors.surfaceMuted, AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
