// features/auth/widgets/login_header.dart
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadow.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key, this.onToggleTheme});

  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(11),
            boxShadow: AppShadows.control,
          ),
          child: const Icon(
            Icons.local_library_outlined,
            color: AppColors.onPrimary,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'LibraryHub',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
            letterSpacing: -0.1,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: onToggleTheme ?? () {},
          tooltip: 'Toggle theme',
          icon: const Icon(
            Icons.dark_mode_outlined,
            color: AppColors.textSecondary,
            size: 22,
          ),
        ),
      ],
    );
  }
}
