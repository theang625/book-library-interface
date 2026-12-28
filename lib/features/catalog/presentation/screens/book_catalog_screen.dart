import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/role_guard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/shimmer_list.dart';
import '../providers/catalog_providers.dart';
import '../widgets/book_card.dart';
import '../widgets/google_books_import_sheet.dart';

class BookCatalogScreen extends ConsumerStatefulWidget {
  const BookCatalogScreen({super.key});

  @override
  ConsumerState<BookCatalogScreen> createState() => _BookCatalogScreenState();
}

class _BookCatalogScreenState extends ConsumerState<BookCatalogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 240) {
      ref.read(catalogListProvider.notifier).loadMore();
    }
  }

  Future<void> _openGoogleBooksImport() async {
    final imported = await showGoogleBooksImportSheet(context);
    if (imported != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported "${imported.title}" into catalog.')),
      );
      context.push('/books/${imported.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = RoleGuard.effectiveRole(ref.watch(currentUserRoleProvider));
    final canManage = RoleGuard.canManageCatalog(role);
    final catalogAsync = ref.watch(catalogListProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategoryId = catalogAsync.value?.selectedCategoryId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Catalog'),
        actions: [
          IconButton(
            tooltip: 'AI Assistant',
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.aiAccent,
            ),
            onPressed: () => context.push('/ai-assistant'),
          ),
          IconButton(
            tooltip: 'Categories',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push('/categories'),
          ),
          if (canManage)
            IconButton(
              tooltip: 'Import from Google Books',
              icon: const Icon(Icons.cloud_download_outlined),
              onPressed: _openGoogleBooksImport,
            ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/books/new'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Book'),
            )
          : null,
      body: Column(
        children: [
          // Debounced search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {});
                ref.read(catalogListProvider.notifier).setSearchDebounced(value);
              },
              decoration: InputDecoration(
                hintText: 'Search books by title...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          ref
                              .read(catalogListProvider.notifier)
                              .setSearchDebounced('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Category chip filters
          SizedBox(
            height: 46,
            child: categoriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (categories) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final isSelected = selectedCategoryId == null;
                    return ChoiceChip(
                      label: const Text('All'),
                      selected: isSelected,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => ref
                          .read(catalogListProvider.notifier)
                          .selectCategory(null),
                    );
                  }
                  final category = categories[index - 1];
                  final isSelected = selectedCategoryId == category.id;
                  return ChoiceChip(
                    label: Text(category.name),
                    selected: isSelected,
                    labelStyle: TextStyle(
                      color:
                          isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => ref
                        .read(catalogListProvider.notifier)
                        .selectCategory(isSelected ? null : category.id),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Book list with infinite scroll
          Expanded(
            child: catalogAsync.when(
              loading: () => const ShimmerList(itemCount: 6, itemHeight: 102),
              error: (error, _) => ErrorState(
                message: error.toString(),
                onRetry: () => ref.read(catalogListProvider.notifier).refresh(),
              ),
              data: (state) {
                if (state.books.isEmpty) {
                  return EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'No books found',
                    message: state.search.isNotEmpty ||
                            state.selectedCategoryId != null
                        ? 'Try clearing your search or selecting another category.'
                        : 'Add your first book or import one from Google Books.',
                    actionLabel: canManage ? 'Import from Google Books' : null,
                    onAction: canManage ? _openGoogleBooksImport : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(catalogListProvider.notifier).refresh(),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: state.books.length +
                        (state.isLoadingMore || state.loadMoreError != null
                            ? 1
                            : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= state.books.length) {
                        if (state.loadMoreError != null) {
                          return Center(
                            child: TextButton.icon(
                              onPressed: () => ref
                                  .read(catalogListProvider.notifier)
                                  .loadMore(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Failed to load more. Retry'),
                            ),
                          );
                        }
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }

                      final book = state.books[index];
                      return BookCard(
                        book: book,
                        onTap: () => context.push('/books/${book.id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
