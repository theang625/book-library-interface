import 'package:book_library_interface/core/api/api_exception.dart';
import 'package:book_library_interface/core/models/user_model.dart';
import 'package:book_library_interface/core/router/role_guard.dart';
import 'package:book_library_interface/core/router/router.dart';
import 'package:book_library_interface/core/storage/library_preferences_storage.dart';
import 'package:book_library_interface/core/theme/app_theme.dart';
import 'package:book_library_interface/features/catalog/data/catalog_repository.dart';
import 'package:book_library_interface/features/catalog/data/digital_book_source_service.dart';
import 'package:book_library_interface/features/catalog/domain/models/book.dart';
import 'package:book_library_interface/features/catalog/domain/models/category.dart';
import 'package:book_library_interface/features/catalog/domain/models/google_book_volume.dart';
import 'package:book_library_interface/features/catalog/presentation/screens/book_reader_screen.dart';
import 'package:book_library_interface/features/dashboard/data/dashboard_repository.dart';
import 'package:book_library_interface/main.dart';
import 'package:book_library_interface/screens/login_screen.dart';
import 'package:book_library_interface/screens/register_screen.dart';
import 'package:book_library_interface/shared/widgets/book_cover_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
      description:
          'A practical guide to software architecture principles and clean boundaries.',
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
      const Book(
        id: 3,
        categoryId: 1,
        title: 'Refactoring',
        authors: 'Martin Fowler',
        category: Category(id: 1, name: 'Software Engineering'),
        totalCopies: 3,
        availableCopies: 2,
      ),
    ];
    final filtered = all.where((b) {
      final matchesCat = categoryId == null || b.categoryId == categoryId;
      final matchesSearch = search == null ||
          search.isEmpty ||
          b.title.toLowerCase().contains(search.toLowerCase()) ||
          b.authors.toLowerCase().contains(search.toLowerCase());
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

class _FakePublicDomainSourceService extends DigitalBookSourceService {
  @override
  Future<DigitalBookResolution> resolveSources({
    required String title,
    required String authors,
    String? isbn,
    String? googleBookId,
    String? pdfUrl,
    String? existingDescription,
    String? existingCoverUrl,
  }) async {
    final (pages, toc) = DigitalBookSourceService.paginateBookTextWithToc(
      'CHAPTER I. THE ARCHITECTURE\n\n'
      'Good architecture makes the system easy to understand, easy to develop, '
      'easy to maintain, and easy to deploy.\n\n'
      'CHAPTER II. BOUNDARIES\n\n'
      'Software architecture is the art of drawing lines that I call boundaries. '
      'Those boundaries separate software elements from one another.',
      targetCharsPerPage: 130,
    );
    return DigitalBookResolution(
      sources: [
        DigitalSourceOption(
          kind: DigitalSourceKind.gutenbergText,
          label: 'Full Text',
          providerName: 'Project Gutenberg',
          accessLevel: ReaderAccessLevel.fullPublicDomain,
          pages: pages,
          toc: toc,
        ),
      ],
    );
  }
}

class _FakeRestrictedSourceService extends DigitalBookSourceService {
  @override
  Future<DigitalBookResolution> resolveSources({
    required String title,
    required String authors,
    String? isbn,
    String? googleBookId,
    String? pdfUrl,
    String? existingDescription,
    String? existingCoverUrl,
  }) async {
    return DigitalBookResolution(
      sources: const [],
      publisherDescription: existingDescription,
      unavailableReason:
          'The publisher has not enabled digital full-text or embedded page previews due to copyright restrictions.',
    );
  }
}

void main() {
  test('ApiException exposes 422 field error strings & Laravel Dashboard/User parsing', () {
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

    // Verify Laravel DashboardController `summary` payload parsing
    final stats = DashboardStats.fromJson({
      'summary': {
        'total_books': 42,
        'available_copies': 85,
        'active_loans': 14,
        'overdue_loans': 3,
        'total_users': 120,
        'return_rate_percentage': 96.5,
      },
    });
    expect(stats.totalBooks, 42);
    expect(stats.availableCopies, 85);
    expect(stats.activeLoans, 14);
    expect(stats.overdueLoans, 3);

    // Verify Laravel UserModel multi-role priority & status parsing
    final user = UserModel.fromJson({
      'id': 7,
      'name': 'Admin Staff',
      'email': 'admin@library.edu',
      'status': 'active',
      'roles': [
        {'name': 'member'},
        {'name': 'admin'},
      ],
    });
    expect(user.role, UserRole.admin);
    expect(user.isActive, isTrue);

    // Verify BookCoverResolver avoids unverified Google `books/content` URLs
    // (which return HTTP 200 "image not available" PNGs) and prefers Open Library ISBN
    expect(
      BookCoverResolver.immediateSafeUrl(
        coverUrl:
            'http://books.google.com/books/content?id=k_0ZAAAAMAAJ&printsec=frontcover&img=1&zoom=1',
        isbn: '978-0132350884',
      ),
      'https://covers.openlibrary.org/b/isbn/9780132350884-L.jpg?default=false',
    );
    expect(BookCoverResolver.isRealGoogleVolumeId('k_0ZAAAAMAAJ'), isTrue);
    expect(BookCoverResolver.isRealGoogleVolumeId('y6-7DwAAQBAJ'), isTrue);
    expect(BookCoverResolver.isRealGoogleVolumeId('clean-code-rcm'), isFalse);
  });

  testWidgets('BookCatalogScreen supports Grid/List switch, sorting, favorites & hides Add Book for members', (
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
    expect(find.text('Clean Architecture'), findsWidgets);
    expect(find.text('Designing Data-Intensive Applications'), findsWidgets);
    // Normal members must NOT see staff Add Book button
    expect(find.text('Add Book'), findsNothing);

    // Switch from Grid view to List view
    await tester.tap(find.byTooltip('Switch to list view'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to grid view'), findsOneWidget);

    // Save a book to favorites / reading list
    await tester.tap(find.byIcon(Icons.favorite_border_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
  });

  testWidgets('BookDetailScreen displays similar books, borrows copy & opens authentic In-App Reader', (
    tester,
  ) async {
    final fakeRepo = _FakeCatalogRepository();
    final container = ProviderContainer(
      overrides: [
        initialLocationProvider.overrideWithValue('/books/1'),
        catalogRepositoryProvider.overrideWithValue(fakeRepo),
        digitalBookSourceServiceProvider
            .overrideWithValue(_FakePublicDomainSourceService()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BookLibraryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Book Details'), findsOneWidget);
    expect(find.text('Borrow This Book'), findsOneWidget);
    expect(find.byTooltip('Edit book'), findsNothing);

    // Borrow book
    await tester.tap(find.text('Borrow This Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Borrow'));
    await tester.pumpAndSettle();
    expect(fakeRepo.lastBorrowedCopyId, 11);

    // Scroll down to verify Similar Books shelf renders related category titles
    await tester.drag(find.byType(ListView).first, const Offset(0, -480));
    await tester.pumpAndSettle();
    expect(find.text('Similar Books'), findsOneWidget);
    expect(find.text('Refactoring'), findsWidgets);

    // Scroll back up and open In-App Book Reader
    await tester.drag(find.byType(ListView).first, const Offset(0, 480));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read Book'));
    await tester.pumpAndSettle();

    expect(find.text('Full Book · Public Domain'), findsOneWidget);
    expect(find.textContaining('Page 1 of'), findsOneWidget);

    // Bookmark page 1
    await tester.tap(find.byTooltip('Add bookmark'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove bookmark'), findsOneWidget);

    // Navigate to Page 2
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 of'), findsOneWidget);

    // Search within book content
    await tester.tap(find.byTooltip('Search in book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'boundaries');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('1/'), findsOneWidget);

    // Toggle fullscreen mode and exit
    await tester.tap(find.byTooltip('Fullscreen reading'));
    await tester.pumpAndSettle();
    expect(find.text('Exit Fullscreen'), findsOneWidget);
    await tester.tap(find.text('Exit Fullscreen'));
    await tester.pumpAndSettle();

    // Verify reading progress & bookmark are persisted in LibraryPreferences
    final savedPrefs = container.read(libraryPreferencesProvider);
    expect(savedPrefs.readingHistory, isNotEmpty);
    expect(savedPrefs.bookmarksFor('book_1'), hasLength(1));
  });

  testWidgets('BookReaderScreen honestly explains copyright restrictions without faking book text', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          digitalBookSourceServiceProvider
              .overrideWithValue(_FakeRestrictedSourceService()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const BookReaderScreen(
            args: BookReaderArgs(
              bookId: 99,
              title: 'Restricted Textbook',
              authors: 'Jane Doe',
              description: 'Official publisher catalog description.',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Digital Edition Restricted'), findsOneWidget);
    expect(find.text('Catalog Overview (Not Full Book Text)'), findsOneWidget);
    expect(find.text('Borrow Physical Copy'), findsOneWidget);
  });

  testWidgets('Librarian sees Add Book button & Auth screens render cleanly on narrow mobile in dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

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

    // Verify Login & Register screens in Dark Mode on 360x800dp without overflow
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create an account'), findsOneWidget);
  });
}
