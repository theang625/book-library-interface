import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/dio_client.dart';
import '../domain/models/inventory_model.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(dio: ref.watch(dioClientProvider));
});

class InventoryDataBundle {
  final InventorySummaryModel summary;
  final List<BookInventoryModel> books;

  const InventoryDataBundle({required this.summary, required this.books});
}

class InventoryRepository {
  final Dio? dio;

  InventoryRepository({this.dio});

  /// Fetches summary (`GET /inventory/summary`) and per-book stock (`GET /inventory`).
  /// Uses realistic mock inventory fallback when backend endpoints are not connected yet.
  Future<InventoryDataBundle> fetchInventory({
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/inventory');
        final data = response.data;

        Map<String, dynamic> summaryMap = <String, dynamic>{};
        List<dynamic> rawList = const [];

        if (data is Map<String, dynamic>) {
          if (data['summary'] is Map<String, dynamic>) {
            summaryMap = data['summary'] as Map<String, dynamic>;
          } else {
            final summaryRes = await dio!.get('/inventory/summary');
            final summaryRaw = summaryRes.data;
            if (summaryRaw is Map<String, dynamic>) {
              summaryMap = summaryRaw['data'] is Map<String, dynamic>
                  ? summaryRaw['data'] as Map<String, dynamic>
                  : summaryRaw;
            }
          }

          final booksNode = data['books'];
          if (booksNode is Map<String, dynamic>) {
            rawList = booksNode['data'] as List<dynamic>? ?? const [];
          } else if (booksNode is List<dynamic>) {
            rawList = booksNode;
          } else if (data['data'] is List<dynamic>) {
            rawList = data['data'] as List<dynamic>;
          }
        } else if (data is List<dynamic>) {
          rawList = data;
        }

        return InventoryDataBundle(
          summary: InventorySummaryModel.fromJson(summaryMap),
          books: rawList
              .whereType<Map<String, dynamic>>()
              .map(BookInventoryModel.fromJson)
              .toList(),
        );
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 350));
    final books = _mockBooks();
    return InventoryDataBundle(
      summary: _computeSummary(books),
      books: books,
    );
  }

  /// Fetches per-copy inventory detail for one book (`GET /books/{id}/inventory`).
  Future<List<InventoryCopyItem>> fetchBookCopies(
    BookInventoryModel book, {
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/books/${book.bookId}/inventory');
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? ((data['copies'] ?? data['book_copies'] ?? data['data'])
                      as List<dynamic>? ??
                  [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(InventoryCopyItem.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 220));
    return book.copies;
  }

  InventorySummaryModel _computeSummary(List<BookInventoryModel> books) {
    int totalCopies = 0;
    int availableCopies = 0;
    int borrowedCopies = 0;
    int damagedCopies = 0;
    int newCount = 0;
    int goodCount = 0;
    int fairCount = 0;

    for (final book in books) {
      totalCopies += book.totalCopies;
      availableCopies += book.availableCopies;
      borrowedCopies += book.borrowedCopies;
      damagedCopies += book.damagedCopies;
      for (final copy in book.copies) {
        switch (copy.condition) {
          case 'new':
            newCount++;
          case 'good':
            goodCount++;
          case 'fair':
            fairCount++;
        }
      }
    }

    return InventorySummaryModel(
      totalBooks: books.length,
      totalCopies: totalCopies,
      availableCopies: availableCopies,
      borrowedCopies: borrowedCopies,
      damagedCopies: damagedCopies,
      newCount: newCount,
      goodCount: goodCount,
      fairCount: fairCount,
    );
  }

  List<BookInventoryModel> _mockBooks() {
    return const [
      BookInventoryModel(
        bookId: 1,
        title: 'Dune',
        authors: 'Frank Herbert',
        isbn: '9780441172719',
        categoryName: 'Fiction',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
        coverAccent: Color(0xFF3F51B5),
        totalCopies: 5,
        availableCopies: 3,
        borrowedCopies: 2,
        damagedCopies: 0,
        copies: [
          InventoryCopyItem(
            id: 11,
            barcode: 'LIB-00001425',
            condition: 'new',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 12,
            barcode: 'LIB-00001426',
            condition: 'good',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 13,
            barcode: 'LIB-00001427',
            condition: 'good',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 14,
            barcode: 'LIB-00001428',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 15,
            barcode: 'LIB-00001429',
            condition: 'fair',
            status: 'borrowed',
          ),
        ],
      ),
      BookInventoryModel(
        bookId: 2,
        title: 'Atomic Habits',
        authors: 'James Clear',
        isbn: '9780735211292',
        categoryName: 'Self-Help',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        coverAccent: Color(0xFFC62828),
        totalCopies: 4,
        availableCopies: 0,
        borrowedCopies: 4,
        damagedCopies: 1,
        copies: [
          InventoryCopyItem(
            id: 21,
            barcode: 'LIB-00002089',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 22,
            barcode: 'LIB-00002090',
            condition: 'fair',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 23,
            barcode: 'LIB-00002091',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 24,
            barcode: 'LIB-00002092',
            condition: 'damaged',
            status: 'borrowed',
          ),
        ],
      ),
      BookInventoryModel(
        bookId: 3,
        title: 'Clean Code',
        authors: 'Robert C. Martin',
        isbn: '9780132350884',
        categoryName: 'Technology',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
        coverAccent: Color(0xFF0F766E),
        totalCopies: 4,
        availableCopies: 1,
        borrowedCopies: 3,
        damagedCopies: 0,
        copies: [
          InventoryCopyItem(
            id: 31,
            barcode: 'LIB-00003101',
            condition: 'new',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 32,
            barcode: 'LIB-00003102',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 33,
            barcode: 'LIB-00003103',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 34,
            barcode: 'LIB-00003104',
            condition: 'new',
            status: 'borrowed',
          ),
        ],
      ),
      BookInventoryModel(
        bookId: 4,
        title: 'Project Hail Mary',
        authors: 'Andy Weir',
        isbn: '9780593135204',
        categoryName: 'Science',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780593135204-M.jpg',
        coverAccent: Color(0xFF2E7D32),
        totalCopies: 6,
        availableCopies: 5,
        borrowedCopies: 1,
        damagedCopies: 1,
        copies: [
          InventoryCopyItem(
            id: 41,
            barcode: 'LIB-00004816',
            condition: 'new',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 42,
            barcode: 'LIB-00004817',
            condition: 'good',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 43,
            barcode: 'LIB-00004818',
            condition: 'good',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 44,
            barcode: 'LIB-00004819',
            condition: 'fair',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 45,
            barcode: 'LIB-00004820',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 46,
            barcode: 'LIB-00004821',
            condition: 'damaged',
            status: 'available',
          ),
        ],
      ),
      BookInventoryModel(
        bookId: 5,
        title: 'Designing Data-Intensive Applications',
        authors: 'Martin Kleppmann',
        isbn: '9781449373320',
        categoryName: 'Technology',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-M.jpg',
        coverAccent: Color(0xFF5E35B1),
        totalCopies: 3,
        availableCopies: 1,
        borrowedCopies: 2,
        damagedCopies: 0,
        copies: [
          InventoryCopyItem(
            id: 51,
            barcode: 'LIB-00005510',
            condition: 'fair',
            status: 'available',
          ),
          InventoryCopyItem(
            id: 52,
            barcode: 'LIB-00005511',
            condition: 'good',
            status: 'borrowed',
          ),
          InventoryCopyItem(
            id: 53,
            barcode: 'LIB-00005512',
            condition: 'good',
            status: 'borrowed',
          ),
        ],
      ),
    ];
  }
}
