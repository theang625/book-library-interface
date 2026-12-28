import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/router/role_guard.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../features/auth/widgets/login_header.dart';
import '../features/auth/widgets/register_card.dart';
import '../features/controllers/register_controller.dart';
import '../shared/widgets/status_banner.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    this.onToggleTheme,
    this.onCreateAccount,
    this.onSignedIn,
  });

  final VoidCallback? onToggleTheme;
  final VoidCallback? onCreateAccount;
  final VoidCallback? onSignedIn;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _controller = RegisterController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    FocusScope.of(context).unfocus();
    final ok = await _controller.register();
    if (!mounted || !ok) return;

    ref
        .read(currentUserRoleProvider.notifier)
        .setRole(TokenStorage.instance.role);

    if (widget.onSignedIn != null) {
      widget.onSignedIn!();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }
  }

  void _navigateToLogin() {
    if (widget.onCreateAccount != null) {
      widget.onCreateAccount!();
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              LoginScreen(onToggleTheme: widget.onToggleTheme),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final error = _controller.errorMessage;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LoginHeader(onToggleTheme: widget.onToggleTheme),
                  const SizedBox(height: 36),
                  Text(
                    'Create an account',
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 26,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join LibraryHub to borrow books, track due dates, and get AI recommendations.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 20),
                    StatusBanner(message: error),
                  ],
                  const SizedBox(height: 20),
                  RegisterCard(controller: _controller, onSubmit: _onRegister),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: _navigateToLogin,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        textStyle: textTheme.titleSmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Already have an account? Sign in'),
                    ),
                  ),
                  const SizedBox(height: 36),
                  Text(
                    'LibraryHub · Member Portal',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
