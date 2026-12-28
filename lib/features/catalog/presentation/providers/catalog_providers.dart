import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/library_preferences_storage.dart';
import '../../data/catalog_repository.dart';
import '../../domain/models/book.dart';
import '../../domain/models/category.dart';
import '../../domain/models/google_book_volume.dart';

enum CatalogSortOption { newest, title, popularity }

enum CatalogViewMode { grid, list }

// -----------------------------------------------------------------------------
// Categories
// -----------------------------------------------------------------------------

final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<Category>>(
  CategoriesNotifier.new,
);

class CategoriesNotifier extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    return ref.watch(catalogRepositoryProvider).getCategories();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(catalogRepositoryProvider).getCategories(),
    );
  }

  Future<Category> createCategory(String name) async {
    final created =
        await ref.read(catalogRepositoryProvider).createCategory(name);
    final current = state.value ?? const <Category>[];
    state = AsyncData([...current, created]);
    return created;
  }

  Future<Category> updateCategory(int id, String name) async {
    final updated =
        await ref.read(catalogRepositoryProvider).updateCategory(id, name);
    final current = state.value ?? const <Category>[];
    state = AsyncData([
      for (final category in current)
        if (category.id == id) updated else category,
    ]);
    return updated;
  }

  Future<void> deleteCategory(int id) async {
    await ref.read(catalogRepositoryProvider).deleteCategory(id);
    final current = state.value ?? const <Category>[];
    state = AsyncData(current.where((c) => c.id != id).toList());
  }
}

// -----------------------------------------------------------------------------
// Catalog List (debounced search + category filter + sort + offline cache)
// -----------------------------------------------------------------------------

class CatalogListState {
  const CatalogListState({
    this.books = const [],
    this.currentPage = 0,
    this.lastPage = 1,
    this.total = 0,
    this.search = '',
    this.selectedCategoryId,
    this.sort = CatalogSortOption.newest,
    this.viewMode = CatalogViewMode.grid,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.isOfflineCache = false,
  });

  final List<Book> books;
  final int currentPage;
  final int lastPage;
  final int total;
  final String search;
  final int? selectedCategoryId;
  final CatalogSortOption sort;
  final CatalogViewMode viewMode;
  final bool isLoadingMore;
  final String? loadMoreError;
  final bool isOfflineCache;

  bool get hasMore => !isOfflineCache && currentPage < lastPage;

  List<Book> get sortedBooks {
    final copy = List<Book>.of(books);
    switch (sort) {
      case CatalogSortOption.title:
        copy.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case CatalogSortOption.popularity:
        copy.sort((a, b) {
          final popA = a.loansCount ?? a.totalCopies ?? 0;
          final popB = b.loansCount ?? b.totalCopies ?? 0;
          final cmp = popB.compareTo(popA);
          return cmp != 0 ? cmp : b.id.compareTo(a.id);
        });
      case CatalogSortOption.newest:
        break;
    }
    return copy;
  }

  CatalogListState copyWith({
    List<Book>? books,
    int? currentPage,
    int? lastPage,
    int? total,
    String? search,
    int? selectedCategoryId,
    bool clearCategory = false,
    CatalogSortOption? sort,
    CatalogViewMode? viewMode,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    bool? isOfflineCache,
  }) {
    return CatalogListState(
      books: books ?? this.books,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      search: search ?? this.search,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      sort: sort ?? this.sort,
      viewMode: viewMode ?? this.viewMode,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      isOfflineCache: isOfflineCache ?? this.isOfflineCache,
    );
  }
}

final catalogListProvider =
    AsyncNotifierProvider<CatalogListNotifier, CatalogListState>(
  CatalogListNotifier.new,
);

class CatalogListNotifier extends AsyncNotifier<CatalogListState> {
  String _search = '';
  int? _categoryId;
  CatalogSortOption _sort = CatalogSortOption.newest;
  CatalogViewMode _viewMode = CatalogViewMode.grid;
  Timer? _debounce;
  int _requestGeneration = 0;

  @override
  Future<CatalogListState> build() async {
    ref.onDispose(() => _debounce?.cancel());
    return _fetchFirstPage();
  }

  Future<CatalogListState> _fetchFirstPage() async {
    final repo = ref.read(catalogRepositoryProvider);
    try {
      final result = await repo.getBooks(
        page: 1,
        search: _search,
        categoryId: _categoryId,
      );
      if (_search.isEmpty && _categoryId == null && result.items.isNotEmpty) {
        LibraryPreferencesNotifier.cacheCatalogBooks(result.items);
      }
      return CatalogListState(
        books: result.items,
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        total: result.total,
        search: _search,
        selectedCategoryId: _categoryId,
        sort: _sort,
        viewMode: _viewMode,
      );
    } catch (_) {
      if (_search.isEmpty && _categoryId == null) {
        final cached =
            await LibraryPreferencesNotifier.readCachedCatalogBooks();
        if (cached.isNotEmpty) {
          return CatalogListState(
            books: cached,
            currentPage: 1,
            lastPage: 1,
            total: cached.length,
            search: _search,
            selectedCategoryId: _categoryId,
            sort: _sort,
            viewMode: _viewMode,
            isOfflineCache: true,
          );
        }
      }
      rethrow;
    }
  }

  void setSearchDebounced(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (_search == query.trim()) return;
      _search = query.trim();
      refresh();
    });
  }

  void setSearchImmediate(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (_search == trimmed && state.hasValue) return;
    _search = trimmed;
    refresh();
  }

  void selectCategory(int? categoryId) {
    if (_categoryId == categoryId) return;
    _categoryId = categoryId;
    refresh();
  }

  void setSort(CatalogSortOption sort) {
    if (_sort == sort) return;
    _sort = sort;
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(sort: sort));
    }
  }

  void setViewMode(CatalogViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(viewMode: mode));
    }
  }

  Future<void> refresh() async {
    final generation = ++_requestGeneration;
    state = const AsyncLoading();
    try {
      final next = await _fetchFirstPage();
      if (generation == _requestGeneration) {
        state = AsyncData(next);
      }
    } catch (e, st) {
      if (generation == _requestGeneration) {
        state = AsyncError(e, st);
      }
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    final generation = _requestGeneration;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final nextPage = await repo.getBooks(
        page: current.currentPage + 1,
        search: _search,
        categoryId: _categoryId,
      );
      if (generation != _requestGeneration) return;
      state = AsyncData(
        current.copyWith(
          books: [...current.books, ...nextPage.items],
          currentPage: nextPage.currentPage,
          lastPage: nextPage.lastPage,
          total: nextPage.total,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (generation != _requestGeneration) return;
      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          loadMoreError: e.toString(),
        ),
      );
    }
  }

  void removeBookLocally(int bookId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        books: current.books.where((b) => b.id != bookId).toList(),
        total: (current.total - 1).clamp(0, current.total),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Book Detail & Live Inventory
// -----------------------------------------------------------------------------

final bookDetailProvider = FutureProvider.family<Book, int>((ref, bookId) {
  return ref.watch(catalogRepositoryProvider).getBook(bookId);
});

final bookInventoryProvider =
    FutureProvider.family<BookInventory, int>((ref, bookId) {
  return ref.watch(catalogRepositoryProvider).getBookInventory(bookId);
});

// -----------------------------------------------------------------------------
// AI Book Summary (triggered on demand from Book Detail)
// -----------------------------------------------------------------------------

final bookAiSummaryProvider = AsyncNotifierProvider.family<
    BookAiSummaryNotifier, BookAiSummary?, int>(
  BookAiSummaryNotifier.new,
);

class BookAiSummaryNotifier extends AsyncNotifier<BookAiSummary?> {
  BookAiSummaryNotifier(this.bookId);

  final int bookId;

  @override
  Future<BookAiSummary?> build() async => null;

  Future<void> generate() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(catalogRepositoryProvider).summarizeBook(bookId),
    );
  }
}

// -----------------------------------------------------------------------------
// Google Books Search
// -----------------------------------------------------------------------------

final googleBooksSearchProvider =
    AsyncNotifierProvider<GoogleBooksSearchNotifier, List<GoogleBookVolume>>(
  GoogleBooksSearchNotifier.new,
);

class GoogleBooksSearchNotifier extends AsyncNotifier<List<GoogleBookVolume>> {
  @override
  Future<List<GoogleBookVolume>> build() async => const [];

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref
          .read(catalogRepositoryProvider)
          .searchGoogleBooks(query: trimmed, maxResults: 15);
      return result.items;
    });
  }

  void clear() {
    state = const AsyncData([]);
  }
}
