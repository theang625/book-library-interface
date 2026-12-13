import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../../features/catalog/domain/models/book.dart';
import '../../features/catalog/presentation/screens/book_catalog_screen.dart';
import '../../features/catalog/presentation/screens/book_detail_screen.dart';
import '../../features/catalog/presentation/screens/book_form_screen.dart';
import '../../features/catalog/presentation/screens/categories_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/books',
    routes: [
      GoRoute(
        path: '/books',
        builder: (context, state) => const BookCatalogScreen(),
      ),
      GoRoute(
        path: '/books/new',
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
    ],
  );
});
