import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/role_guard.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/theme_provider.dart';
import '../features/auth/widgets/auth_hero_banner.dart';
import '../features/auth/widgets/login_card.dart';
import '../features/auth/widgets/login_header.dart';
import '../features/controllers/login_controller.dart';
import '../shared/widgets/server_url_dialog.dart';
import '../shared/widgets/status_banner.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.onToggleTheme,
    this.onCreateAccount,
    this.onSignedIn,
  });

  final VoidCallback? onToggleTheme;
  final VoidCallback? onCreateAccount;
  final VoidCallback? onSignedIn;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _controller = LoginController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onSignIn() async {
    FocusScope.of(context).unfocus();
    final ok = await _controller.signIn();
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

  void _navigateToRegister() {
    if (widget.onCreateAccount != null) {
      widget.onCreateAccount!();
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              RegisterScreen(onToggleTheme: widget.onToggleTheme),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final error = _controller.errorMessage;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LoginHeader(
                    onToggleTheme:
                        widget.onToggleTheme ??
                        () => ref.read(themeModeProvider.notifier).toggle(),
                    onLongPressBrand: () => showServerUrlDialog(context),
                  ),
                  const SizedBox(height: 40),
                  const AuthHeroBanner(
                    title: 'Welcome back',
                    subtitle:
                        'Sign in to browse books, track your loans, and ask the AI assistant.',
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    StatusBanner(message: error),
                  ],
                  const SizedBox(height: 32),
                  LoginCard(controller: _controller, onSubmit: _onSignIn),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: _navigateToRegister,
                      style: TextButton.styleFrom(
                        foregroundColor: isDark
                            ? AppColors.darkPrimary
                            : AppColors.primary,
                        textStyle: textTheme.titleSmall?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Create an account'),
                    ),
                  ),
                  const SizedBox(height: 96),
                  Text(
                    'LibraryHub · Member Portal',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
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
