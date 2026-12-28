import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../../features/catalog/domain/models/book.dart';
import '../../features/catalog/presentation/screens/book_catalog_screen.dart';
import '../../features/catalog/presentation/screens/book_detail_screen.dart';
import '../../features/catalog/presentation/screens/book_form_screen.dart';
import '../../features/catalog/presentation/screens/categories_screen.dart';
import '../../features/copies/data/book_copies_repository.dart';
import '../../features/copies/presentation/screens/book_copies_screen.dart';
import '../../features/inventory/data/inventory_repository.dart';
import '../../features/inventory/presentation/screens/inventory_overview_screen.dart';
import '../../features/loans/data/loans_repository.dart';
import '../../features/loans/presentation/screens/all_loans_screen.dart';
import '../../features/my_loans/data/my_loans_repository.dart';
import '../../features/my_loans/presentation/screens/my_loans_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/scanner/data/circulation_repository.dart';
import '../../features/scanner/domain/models/circulation_models.dart';
import '../../features/scanner/presentation/screens/barcode_scanner_screen.dart';
import '../../features/users_roles/presentation/screens/roles_permissions_screen.dart';
import '../../features/users_roles/presentation/screens/users_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/register_screen.dart';
import '../../screens/settings_screen.dart';
import '../../screens/splash_screen.dart';
import '../api/dio_client.dart';
import '../storage/token_storage.dart';
import 'role_guard.dart';

final initialLocationProvider = Provider<String>((ref) {
  return TokenStorage.instance.isAuthenticated ? '/home' : '/splash';
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: ref.watch(initialLocationProvider),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          onSignedIn: () => context.go('/home'),
          onCreateAccount: () => context.go('/register'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterScreen(
          onSignedIn: () => context.go('/home'),
          onCreateAccount: () => context.go('/login'),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/books',
        builder: (context, state) => const BookCatalogScreen(),
      ),
      GoRoute(
        path: '/books/new',
        redirect: (context, state) {
          final role =
              RoleGuard.effectiveRole(ref.read(currentUserRoleProvider));
          return RoleGuard.canManageCatalog(role) ? null : '/books';
        },
        builder: (context, state) => const BookFormScreen(),
      ),
      GoRoute(
        path: '/books/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return BookDetailScreen(bookId: id);
        },
      ),
      GoRoute(
        path: '/books/:id/edit',
        redirect: (context, state) {
          final role =
              RoleGuard.effectiveRole(ref.read(currentUserRoleProvider));
          if (!RoleGuard.canManageCatalog(role)) {
            final id = state.pathParameters['id'] ?? '';
            return id.isNotEmpty ? '/books/$id' : '/books';
          }
          return null;
        },
        builder: (context, state) {
          final existing = state.extra is Book ? state.extra as Book : null;
          return BookFormScreen(existingBook: existing);
        },
      ),
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/ai-assistant',
        builder: (context, state) => const AiAssistantScreen(),
      ),
      GoRoute(
        path: '/my-loans',
        builder: (context, state) => MyLoansScreen(
          repository: ref.read(myLoansRepositoryProvider),
          onBrowseBooks: () => context.push('/books'),
        ),
      ),
      GoRoute(
        path: '/loans',
        builder: (context, state) => AllLoansScreen(
          repository: ref.read(loansRepositoryProvider),
          onOpenScanReturn: () =>
              context.push('/scanner', extra: CirculationMode.returnBook),
        ),
      ),
      GoRoute(
        path: '/inventory',
        builder: (context, state) => InventoryOverviewScreen(
          repository: ref.read(inventoryRepositoryProvider),
        ),
      ),
      GoRoute(
        path: '/copies',
        builder: (context, state) => BookCopiesScreen(
          repository: ref.read(bookCopiesRepositoryProvider),
          onOpenScanner: () => context.push('/scanner'),
        ),
      ),
      GoRoute(
        path: '/scanner',
        builder: (context, state) {
          final mode = state.extra is CirculationMode
              ? state.extra as CirculationMode
              : CirculationMode.borrow;
          return BarcodeScannerScreen(
            initialMode: mode,
            repository: ref.read(circulationRepositoryProvider),
          );
        },
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/users',
        builder: (context, state) => UsersScreen(
          onOpenRoles: () => context.push('/roles'),
        ),
      ),
      GoRoute(
        path: '/roles',
        builder: (context, state) => const RolesPermissionsScreen(),
      ),
    ],
  );

  final sub = DioClient.instance.onUnauthorized.listen((_) {
    ref.read(currentUserRoleProvider.notifier).setRole(UserRole.member);
    router.go('/login');
  });
  ref.onDispose(sub.cancel);

  return router;
});
