import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/dio_client.dart';
import '../core/constants/api_constants.dart';
import '../core/models/user_model.dart';
import '../core/router/role_guard.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../shared/widgets/library_hub_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _splashDuration = Duration(milliseconds: 2000);

  late final AnimationController _controller;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  bool _isExiting = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: _splashDuration,
    );

    // Brand name slides up cleanly once the 'LH' book unfolds
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _runLaunchFlow();
  }

  Future<void> _runLaunchFlow() async {
    // Run the 2.0s splash animation and auth session check in parallel
    final results = await Future.wait<dynamic>([
      _controller.forward(),
      _resolveNextRoute(),
    ]);

    if (!mounted) return;
    final nextRoute = results[1] as String;

    // Smooth 180ms dissolve before entering Login or Home
    setState(() => _isExiting = true);
    await Future.delayed(const Duration(milliseconds: 180));
    if (mounted) {
      context.go(nextRoute);
    }
  }

  Future<String> _resolveNextRoute() async {
    final token = await TokenStorage.instance.readToken();
    if (token == null || token.isEmpty) {
      return '/login';
    }

    try {
      final response = await DioClient.instance.get(ApiConstants.me);
      final rawUser = response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : (response['user'] is Map<String, dynamic>
              ? response['user'] as Map<String, dynamic>
              : response);
      final user = UserModel.fromJson(rawUser);
      TokenStorage.instance.saveAuthData(token: token, user: user);
      if (mounted) {
        ref.read(currentUserRoleProvider.notifier).setRole(user.role);
      }
      return '/home';
    } catch (_) {
      await TokenStorage.instance.clear();
      return '/login';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.text;

    return Scaffold(
      body: AnimatedOpacity(
        opacity: _isExiting ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: Stack(
          children: [
            // Soft ambient Indigo-Blue radial backdrop glow
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final glowStrength =
                      (_controller.value * 1.2).clamp(0.0, 1.0);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.08),
                        radius: 0.68,
                        colors: [
                          (isDark ? AppColors.primaryLight : AppColors.primary)
                              .withValues(
                            alpha: (isDark ? 0.14 : 0.07) * glowStrength,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 1.0],
                      ),
                    ),
                  );
                },
              ),
            ),

            SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return LibraryHubLogo(
                          size: 100,
                          progress: _controller.value,
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: Text(
                          'LibraryHub',
                          style: textTheme.titleLarge?.copyWith(
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: titleColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
