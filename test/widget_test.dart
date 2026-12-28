import 'package:book_library_interface/core/api/api_exception.dart';
import 'package:book_library_interface/core/router/role_guard.dart';
import 'package:book_library_interface/core/router/router.dart';
import 'package:book_library_interface/features/catalog/data/catalog_repository.dart';
import 'package:book_library_interface/features/catalog/domain/models/book.dart';
import 'package:book_library_interface/features/catalog/domain/models/category.dart';
import 'package:book_library_interface/features/catalog/domain/models/google_book_volume.dart';
import 'package:book_library_interface/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCatalogRepository implements CatalogRepository {
  int? lastBorrowedCopyId;

  @override
  Future<List<Category>> getCategories() async {
    return const [
      Category(id: 1, name: 'Software Engineering', booksCount: 2),
      Category(id: 2, name: 'Data Science', booksCount: 1),
    ];
  }

  @override
  Future<Book> getBook(int id) async {
    return const Book(
      id: 1,
      categoryId: 1,
      title: 'Clean Architecture',
      authors: 'Robert C. Martin',
      isbn: '9780134494166',
      category: Category(id: 1, name: 'Software Engineering'),
    );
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
      copies: [
        BookInventoryCopy(
          id: 11,
          barcode: 'LIB-00001425',
          condition: 'new',
          isAvailable: true,
        ),
      ],
    );
  }

  @override
  Future<BorrowedLoanResult> borrowBook({
    required int bookId,
    int? bookCopyId,
  }) async {
    lastBorrowedCopyId = bookCopyId;
    return BorrowedLoanResult(
      loanId: 700,
      message: 'Book borrowed successfully.',
      barcode: 'LIB-00001425',
      dueAt: DateTime(2027, 1, 11),
    );
  }

  @override
  Future<BookAiSummary> summarizeBook(int bookId) async {
    return const BookAiSummary(
      bookId: 1,
      title: 'Clean Architecture',
      synopsis:
          'Clean Architecture explains how to separate business rules from frameworks and databases.',
      keyThemes: ['SOLID Principles', 'Dependency Rule'],
      targetAudience: 'Software Engineers',
      difficultyLevel: 'Intermediate',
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

  testWidgets('BookCatalogScreen hides Add Book for members by default', (
    tester,
  ) async {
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
    // Normal members must NOT see staff Add Book button
    expect(find.text('Add Book'), findsNothing);
  });

  testWidgets('Member can open BookDetailScreen and borrow a book', (
    tester,
  ) async {
    final fakeRepo = _FakeCatalogRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/books/1'),
          catalogRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const BookLibraryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Book Details'), findsOneWidget);
    expect(find.text('Borrow This Book'), findsOneWidget);
    // Member must not see staff edit/delete actions
    expect(find.byTooltip('Edit book'), findsNothing);
    expect(find.byTooltip('Delete book'), findsNothing);

    await tester.tap(find.text('Borrow This Book'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Borrow'), findsOneWidget);
    await tester.tap(find.text('Confirm Borrow'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastBorrowedCopyId, 11);
    expect(find.textContaining('Book borrowed successfully.'), findsOneWidget);

    // Tap Read Book to open the 100% in-app book reader
    expect(find.text('Read Book'), findsOneWidget);
    await tester.tap(find.text('Read Book'));
    await tester.pumpAndSettle();

    expect(find.text('In-App Reader'), findsOneWidget);
    expect(find.text('Book Pages'), findsOneWidget);
    expect(find.textContaining('Page 1 of'), findsOneWidget);
  });

  testWidgets('Librarian sees Add Book button on BookCatalogScreen', (
    tester,
  ) async {
    final fakeRepo = _FakeCatalogRepository();
    final container = ProviderContainer(
      overrides: [
        initialLocationProvider.overrideWithValue('/books'),
        catalogRepositoryProvider.overrideWithValue(fakeRepo),
      ],
    );
    addTearDown(container.dispose);
    container.read(currentUserRoleProvider.notifier).setRole(UserRole.librarian);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BookLibraryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Book'), findsOneWidget);
  });
}
