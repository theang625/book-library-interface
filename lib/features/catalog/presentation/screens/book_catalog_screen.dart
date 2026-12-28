import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/role_guard.dart';
import '../../../../core/storage/library_preferences_storage.dart';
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
    if (currentScroll >= maxScroll - 260) {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final role = RoleGuard.effectiveRole(ref.watch(currentUserRoleProvider));
    final canManage = RoleGuard.canManageCatalog(role);
    final catalogAsync = ref.watch(catalogListProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final prefs = ref.watch(libraryPreferencesProvider);

    final stateVal = catalogAsync.value;
    final selectedCategoryId = stateVal?.selectedCategoryId;
    final currentSort = stateVal?.sort ?? CatalogSortOption.newest;
    final viewMode = stateVal?.viewMode ?? CatalogViewMode.grid;

    // Keep text field synced if search was triggered from Home Screen
    if (stateVal != null &&
        stateVal.search != _searchController.text &&
        !FocusScope.of(context).hasFocus) {
      _searchController.text = stateVal.search;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Catalog'),
        actions: [
          IconButton(
            tooltip: viewMode == CatalogViewMode.grid
                ? 'Switch to list view'
                : 'Switch to grid view',
            icon: Icon(
              viewMode == CatalogViewMode.grid
                  ? Icons.view_list_rounded
                  : Icons.grid_view_rounded,
            ),
            onPressed: () {
              ref.read(catalogListProvider.notifier).setViewMode(
                    viewMode == CatalogViewMode.grid
                        ? CatalogViewMode.list
                        : CatalogViewMode.grid,
                  );
            },
          ),
          PopupMenuButton<CatalogSortOption>(
            tooltip: 'Sort books',
            icon: const Icon(Icons.sort_rounded),
            initialValue: currentSort,
            onSelected: (sort) =>
                ref.read(catalogListProvider.notifier).setSort(sort),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: CatalogSortOption.newest,
                child: Text('Sort: Newest Added'),
              ),
              PopupMenuItem(
                value: CatalogSortOption.popularity,
                child: Text('Sort: Most Popular'),
              ),
              PopupMenuItem(
                value: CatalogSortOption.title,
                child: Text('Sort: Title (A–Z)'),
              ),
            ],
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
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {});
                ref
                    .read(catalogListProvider.notifier)
                    .setSearchDebounced(value);
              },
              decoration: InputDecoration(
                hintText: 'Search by title, author, or ISBN...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          ref
                              .read(catalogListProvider.notifier)
                              .setSearchImmediate('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Category filter chips
          SizedBox(
            height: 44,
            child: categoriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (categories) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final category = isAll ? null : categories[index - 1];
                  final isSelected = isAll
                      ? selectedCategoryId == null
                      : selectedCategoryId == category!.id;

                  return ChoiceChip(
                    label: Text(isAll ? 'All' : category!.name),
                    selected: isSelected,
                    selectedColor:
                        isDark ? AppColors.darkPrimary : AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? (isDark ? AppColors.darkOnPrimary : Colors.white)
                          : (isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    onSelected: (_) => ref
                        .read(catalogListProvider.notifier)
                        .selectCategory(
                          isAll
                              ? null
                              : (isSelected ? null : category!.id),
                        ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Offline cache banner if displaying offline cached books
          if (stateVal?.isOfflineCache == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Offline mode · Showing cached catalog books',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onAccentSoft,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.read(catalogListProvider.notifier).refresh(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(56, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),

          // Main Catalog Grid or List
          Expanded(
            child: catalogAsync.when(
              loading: () => const ShimmerList(itemCount: 6, itemHeight: 102),
              error: (error, _) => ErrorState(
                message: error.toString(),
                onRetry: () => ref.read(catalogListProvider.notifier).refresh(),
              ),
              data: (state) {
                final books = state.sortedBooks;
                if (books.isEmpty) {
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
                  child: viewMode == CatalogViewMode.grid
                      ? CustomScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverPadding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 6, 16, 16),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 200,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.62,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final book = books[index];
                                    final isFav =
                                        prefs.isFavorite(book.uniqueKey);
                                    return BookGridCard(
                                      book: book,
                                      isFavorite: isFav,
                                      onToggleFavorite: () => ref
                                          .read(libraryPreferencesProvider
                                              .notifier)
                                          .toggleFavoriteBook(book),
                                      onTap: () =>
                                          context.push('/books/${book.id}'),
                                    );
                                  },
                                  childCount: books.length,
                                ),
                              ),
                            ),
                            if (state.isLoadingMore ||
                                state.loadMoreError != null)
                              SliverToBoxAdapter(
                                child: _buildLoadMoreFooter(state),
                              ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 80),
                            ),
                          ],
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                          itemCount: books.length +
                              (state.isLoadingMore ||
                                      state.loadMoreError != null
                                  ? 1
                                  : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index >= books.length) {
                              return _buildLoadMoreFooter(state);
                            }
                            final book = books[index];
                            final isFav = prefs.isFavorite(book.uniqueKey);
                            return BookCard(
                              book: book,
                              isFavorite: isFav,
                              onToggleFavorite: () => ref
                                  .read(libraryPreferencesProvider.notifier)
                                  .toggleFavoriteBook(book),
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

  Widget _buildLoadMoreFooter(CatalogListState state) {
    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: TextButton.icon(
            onPressed: () => ref.read(catalogListProvider.notifier).loadMore(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Failed to load more. Retry'),
          ),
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
}
