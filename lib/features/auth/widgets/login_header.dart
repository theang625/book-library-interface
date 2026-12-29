import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/library_hub_logo.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key, this.onToggleTheme});

  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        const LibraryHubLogo(
          size: 38,
          borderRadius: 11,
          showShadow: false,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'LibraryHub',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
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
            size: 21,
          ),
        ),
      ],
    );
  }
}
