import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../features/auth/widgets/login_card.dart';
import '../features/auth/widgets/login_header.dart';
import '../features/controllers/login_controller.dart';
import '../shared/widgets/status_banner.dart';

class LoginScreen extends StatefulWidget {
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
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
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

    if (widget.onSignedIn != null) {
      widget.onSignedIn!();
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Signed in successfully')));
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  const SizedBox(height: 48),
                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sign in to browse books, track your loans, and ask the AI assistant.',
                    style: TextStyle(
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
                  LoginCard(controller: _controller, onSubmit: _onSignIn),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: widget.onCreateAccount ?? () {},
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Create an account'),
                    ),
                  ),
                  const SizedBox(height: 48),
                  const Text(
                    'LibraryHub · Member Portal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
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
