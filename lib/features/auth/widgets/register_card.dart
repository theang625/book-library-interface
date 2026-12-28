import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_input_decoration.dart';
import '../../../core/theme/app_shadow.dart';
import '../../../features/controllers/register_controller.dart';

class RegisterCard extends StatelessWidget {
  const RegisterCard({
    super.key,
    required this.controller,
    required this.onSubmit,
  });

  final RegisterController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final hasError = controller.errorMessage != null;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderFaint),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FieldLabel('Full name'),
          const SizedBox(height: 8),
          TextField(
            controller: controller.nameController,
            textInputAction: TextInputAction.next,
            onChanged: (_) => controller.clearError(),
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
            decoration: appInputDecoration(
              hintText: 'Full name',
              prefixIcon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Email'),
          const SizedBox(height: 8),
          TextField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => controller.clearError(),
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
            decoration: appInputDecoration(
              hintText: 'example@libraryhub.org',
              prefixIcon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Password'),
          const SizedBox(height: 8),
          TextField(
            controller: controller.passwordController,
            obscureText: controller.obscurePassword,
            textInputAction: TextInputAction.next,
            onChanged: (_) => controller.clearError(),
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
            decoration: appInputDecoration(
              hintText: 'Create a password',
              prefixIcon: Icons.lock_outline_rounded,
              hasError: hasError,
              suffixIcon: IconButton(
                onPressed: controller.toggleObscurePassword,
                icon: Icon(
                  controller.obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'At least 8 characters',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Confirm password'),
          const SizedBox(height: 8),
          TextField(
            controller: controller.confirmPasswordController,
            obscureText: controller.obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onChanged: (_) => controller.clearError(),
            onSubmitted: (_) => onSubmit(),
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
            decoration: appInputDecoration(
              hintText: 'Re-enter your password',
              prefixIcon: Icons.lock_outline_rounded,
              hasError: hasError,
              suffixIcon: IconButton(
                onPressed: controller.toggleObscureConfirmPassword,
                icon: Icon(
                  controller.obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => controller.setAgreeToTerms(!controller.agreeToTerms),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: controller.agreeToTerms,
                    onChanged: controller.setAgreeToTerms,
                    activeColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    side: const BorderSide(color: AppColors.border, width: 1.5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'I agree to the LibraryHub Terms and Borrowing Policy',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 13.5,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: controller.isLoading ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: controller.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : const Text('Create account'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text(
      text,
      style: textTheme.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }
}
