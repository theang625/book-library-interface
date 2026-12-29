import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadow.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({
    super.key,
    this.onToggleTheme,
    this.onLongPressBrand,
  });

  final VoidCallback? onToggleTheme;
  final VoidCallback? onLongPressBrand;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPress: onLongPressBrand,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: isDark ? null : AppShadows.control,
                  ),
                  child: const Icon(
                    Icons.local_library_outlined,
                    color: AppColors.onPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'LibraryHub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: onToggleTheme ?? () {},
          tooltip: 'Toggle theme',
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
            size: 22,
          ),
        ),
      ],
    );
  }
}
