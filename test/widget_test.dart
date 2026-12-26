import 'package:book_library_interface/core/api/api_exception.dart';
import 'package:book_library_interface/core/router/router.dart';
import 'package:book_library_interface/features/catalog/data/catalog_repository.dart';
import 'package:book_library_interface/features/catalog/domain/models/book.dart';
import 'package:book_library_interface/features/catalog/domain/models/category.dart';
import 'package:book_library_interface/features/catalog/domain/models/google_book_volume.dart';
import 'package:book_library_interface/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCatalogRepository implements CatalogRepository {

  @override
  Future<List<Category>> getCategories() async {
    return const [
      Category(id: 1, name: 'Software Engineering', booksCount: 2),
      Category(id: 2, name: 'Data Science', booksCount: 1),
    ];
  }

  @override
  Future<PaginatedBooks> getBooks({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    final all = [
      const Book(
        id: 1,
        categoryId: 1,
        title: 'Clean Architecture',
        authors: 'Robert C. Martin',
        isbn: '9780134494166',
        category: Category(id: 1, name: 'Software Engineering'),
        totalCopies: 4,
        availableCopies: 3,
      ),
      const Book(
        id: 2,
        categoryId: 2,
        title: 'Designing Data-Intensive Applications',
        authors: 'Martin Kleppmann',
        category: Category(id: 2, name: 'Data Science'),
        totalCopies: 2,
        availableCopies: 0,
      ),
    ];
    final filtered = all.where((b) {
      final matchesCat = categoryId == null || b.categoryId == categoryId;
      final matchesSearch = search == null ||
          search.isEmpty ||
          b.title.toLowerCase().contains(search.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();
    return PaginatedBooks(
      items: filtered,
      currentPage: 1,
      lastPage: 1,
      total: filtered.length,
    );
  }

  @override
  Future<BookInventory> getBookInventory(int id) async {
    return const BookInventory(
      totalCopies: 4,
      availableCopies: 3,
      borrowedCopies: 1,
      conditionBreakdown: {'new': 2, 'good': 2},
    );
  }

  @override
  Future<GoogleBooksSearchResult> searchGoogleBooks({
    required String query,
    int maxResults = 15,
    int startIndex = 0,
  }) async {
    return const GoogleBooksSearchResult(totalItems: 0, items: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('ApiException exposes 422 field error strings', () {
    const exception = ApiException(
      message: 'The given data was invalid.',
      statusCode: 422,
      fieldErrors: {
        'isbn': ['The ISBN has already been taken.'],
      },
    );
    expect(exception.isValidationError, isTrue);
    expect(exception.fieldError('isbn'), 'The ISBN has already been taken.');
    expect(exception.fieldError('title'), isNull);
  });

  testWidgets('BookCatalogScreen renders categories and books', (tester) async {
    final fakeRepo = _FakeCatalogRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/books'),
          catalogRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const BookLibraryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Book Catalog'), findsOneWidget);
    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.text('Designing Data-Intensive Applications'), findsOneWidget);
    expect(find.text('Software Engineering'), findsWidgets);
  });
}
