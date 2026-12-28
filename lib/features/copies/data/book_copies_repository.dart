import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/dio_client.dart';
import '../domain/models/book_copy_model.dart';

final bookCopiesRepositoryProvider = Provider<BookCopiesRepository>((ref) {
  return BookCopiesRepository(dio: ref.watch(dioClientProvider));
});

class BookCopiesRepository {
  final Dio? dio;
  static List<BookCopyItemModel>? _sharedMockStore;
  static int _sharedNextId = 300;
  static int _sharedNextBarcodeSeq = 6100;

  BookCopiesRepository({this.dio});

  /// Resets the shared mock store (useful for automated tests).
  static void resetMockStore() {
    _sharedMockStore = null;
    _sharedNextId = 300;
    _sharedNextBarcodeSeq = 6100;
  }

  /// Lists all physical copies (`GET /api/v1/book-copies`).
  Future<List<BookCopyItemModel>> fetchCopies({
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/book-copies');
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? (data['data'] as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(BookCopyItemModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    _sharedMockStore ??= _seedCopies();
    return List<BookCopyItemModel>.from(_sharedMockStore!);
  }

  /// Fetches catalog books for the Add Copy picker (`GET /api/v1/books`).
  Future<List<BookOptionModel>> fetchBookOptions({
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/books');
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? (data['data'] as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(BookOptionModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    return _mockBookOptions;
  }

  /// Creates 1 copy via `POST /api/v1/books/{id}/copies` (or `POST /book-copies`).
  Future<BookCopyItemModel> addSingleCopy({
    required BookOptionModel book,
    required String condition,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.post(
          '/books/${book.id}/copies',
          data: {'condition': condition},
        );
        final data = response.data;
        final map = data is Map<String, dynamic>
            ? (data['data'] is Map<String, dynamic>
                  ? data['data'] as Map<String, dynamic>
                  : data)
            : <String, dynamic>{};
        return BookCopyItemModel.fromJson(map);
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    final created = _createLocalCopy(book: book, condition: condition);
    _sharedMockStore ??= _seedCopies();
    _sharedMockStore!.insert(0, created);
    return created;
  }

  /// Creates multiple copies via `POST /api/v1/book-copies/bulk`.
  Future<List<BookCopyItemModel>> addBulkCopies({
    required BookOptionModel book,
    required int quantity,
    required String condition,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.post(
          '/book-copies/bulk',
          data: {
            'book_id': book.id,
            'count': quantity,
            'condition': condition,
          },
        );
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? ((data['copies'] ?? data['data']) as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(BookCopyItemModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 400));
    _sharedMockStore ??= _seedCopies();
    final created = List.generate(
      quantity,
      (_) => _createLocalCopy(book: book, condition: condition),
    );
    _sharedMockStore!.insertAll(0, created);
    return created;
  }

  /// Fetches barcode value/label for a copy (`GET /api/v1/book-copies/{id}/barcode`).
  Future<String> fetchBarcodeValue(
    BookCopyItemModel copy, {
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/book-copies/${copy.id}/barcode');
        final data = response.data;
        if (data is Map<String, dynamic> && data['barcode'] != null) {
          return data['barcode'].toString();
        }
      } catch (_) {
        if (!fallback) rethrow;
      }
    }
    return copy.barcode;
  }

  /// Looks up a copy from the local mock store by barcode (for offline/mock sync).
  BookCopyItemModel? findCachedByBarcode(String barcode) {
    final normalized = barcode.trim().toUpperCase();
    _sharedMockStore ??= _seedCopies();
    for (final item in _sharedMockStore!) {
      if (item.barcode.toUpperCase() == normalized) return item;
    }
    return null;
  }

  /// Updates a copy's status/condition in the local mock store after borrow/return.
  void updateCachedCopy(
    String barcode, {
    String? status,
    String? condition,
  }) {
    final normalized = barcode.trim().toUpperCase();
    _sharedMockStore ??= _seedCopies();
    final idx = _sharedMockStore!.indexWhere(
      (item) => item.barcode.toUpperCase() == normalized,
    );
    if (idx != -1) {
      _sharedMockStore![idx] = _sharedMockStore![idx].copyWith(
        status: status,
        condition: condition,
      );
    }
  }

  BookCopyItemModel _createLocalCopy({
    required BookOptionModel book,
    required String condition,
  }) {
    _sharedNextId++;
    _sharedNextBarcodeSeq++;
    final code = 'LIB-${_sharedNextBarcodeSeq.toString().padLeft(8, '0')}';
    return BookCopyItemModel(
      id: _sharedNextId,
      bookId: book.id,
      bookTitle: book.title,
      bookAuthors: book.authors,
      coverUrl: book.coverUrl,
      coverAccent: book.coverAccent,
      barcode: code,
      condition: condition,
      status: 'available',
      createdAt: DateTime.now(),
    );
  }

  static const List<BookOptionModel> _mockBookOptions = [
    BookOptionModel(
      id: 1,
      title: 'Dune',
      authors: 'Frank Herbert',
      isbn: '9780441172719',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
      coverAccent: Color(0xFF3F51B5),
    ),
    BookOptionModel(
      id: 2,
      title: 'Atomic Habits',
      authors: 'James Clear',
      isbn: '9780735211292',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
      coverAccent: Color(0xFFC62828),
    ),
    BookOptionModel(
      id: 3,
      title: 'Clean Code',
      authors: 'Robert C. Martin',
      isbn: '9780132350884',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
      coverAccent: Color(0xFF0F766E),
    ),
    BookOptionModel(
      id: 4,
      title: 'Project Hail Mary',
      authors: 'Andy Weir',
      isbn: '9780593135204',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780593135204-M.jpg',
      coverAccent: Color(0xFF2E7D32),
    ),
    BookOptionModel(
      id: 5,
      title: 'Designing Data-Intensive Applications',
      authors: 'Martin Kleppmann',
      isbn: '9781449373320',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-M.jpg',
      coverAccent: Color(0xFF5E35B1),
    ),
  ];

  List<BookCopyItemModel> _seedCopies() {
    final now = DateTime.now();
    return [
      BookCopyItemModel(
        id: 11,
        bookId: 1,
        bookTitle: 'Dune',
        bookAuthors: 'Frank Herbert',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
        coverAccent: const Color(0xFF3F51B5),
        barcode: 'LIB-00001425',
        condition: 'new',
        status: 'available',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      BookCopyItemModel(
        id: 14,
        bookId: 1,
        bookTitle: 'Dune',
        bookAuthors: 'Frank Herbert',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
        coverAccent: const Color(0xFF3F51B5),
        barcode: 'LIB-00001428',
        condition: 'good',
        status: 'borrowed',
        createdAt: now.subtract(const Duration(days: 15)),
      ),
      BookCopyItemModel(
        id: 23,
        bookId: 2,
        bookTitle: 'Atomic Habits',
        bookAuthors: 'James Clear',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        coverAccent: const Color(0xFFC62828),
        barcode: 'LIB-00002091',
        condition: 'good',
        status: 'borrowed',
        createdAt: now.subtract(const Duration(days: 22)),
      ),
      BookCopyItemModel(
        id: 24,
        bookId: 2,
        bookTitle: 'Atomic Habits',
        bookAuthors: 'James Clear',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        coverAccent: const Color(0xFFC62828),
        barcode: 'LIB-00002092',
        condition: 'damaged',
        status: 'available',
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      BookCopyItemModel(
        id: 31,
        bookId: 3,
        bookTitle: 'Clean Code',
        bookAuthors: 'Robert C. Martin',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
        coverAccent: const Color(0xFF0F766E),
        barcode: 'LIB-00003101',
        condition: 'new',
        status: 'available',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      BookCopyItemModel(
        id: 44,
        bookId: 4,
        bookTitle: 'Project Hail Mary',
        bookAuthors: 'Andy Weir',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780593135204-M.jpg',
        coverAccent: const Color(0xFF2E7D32),
        barcode: 'LIB-00004819',
        condition: 'fair',
        status: 'available',
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      BookCopyItemModel(
        id: 51,
        bookId: 5,
        bookTitle: 'Designing Data-Intensive Applications',
        bookAuthors: 'Martin Kleppmann',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-M.jpg',
        coverAccent: const Color(0xFF5E35B1),
        barcode: 'LIB-00005510',
        condition: 'good',
        status: 'available',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
    ];
  }
}
