import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/constants/api_constants.dart';
import '../domain/models/book.dart';
import '../domain/models/category.dart';
import '../domain/models/google_book_volume.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(dioClientProvider));
});

class CatalogRepository {
  CatalogRepository(this._dio);

  final Dio _dio;

  // ---------------------------------------------------------------------------
  // Books CRUD & Inventory
  // ---------------------------------------------------------------------------

  Future<PaginatedBooks> getBooks({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.books,
        queryParameters: {
          'page': page,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          'category_id': ?categoryId,
        },
      );
      return PaginatedBooks.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Book> getBook(int id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.bookById(id),
      );
      return Book.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<BookInventory> getBookInventory(int id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.bookInventory(id),
      );
      return BookInventory.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<BorrowedLoanResult> borrowBook({
    required int bookId,
    int? bookCopyId,
  }) async {
    try {
      var targetCopyId = bookCopyId;
      if (targetCopyId == null || targetCopyId <= 0) {
        final copiesRes = await _dio.get<dynamic>(
          ApiConstants.bookCopies,
          queryParameters: {
            'book_id': bookId,
            'status': 'available',
            'per_page': 20,
          },
        );
        final raw = copiesRes.data;
        final list = raw is Map<String, dynamic>
            ? (raw['data'] as List<dynamic>? ?? const [])
            : (raw is List ? raw : const []);
        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(BookInventoryCopy.fromJson)
            .where((c) => c.isAvailable && c.id > 0)
            .toList();
        if (parsed.isEmpty) {
          throw const ApiException(
            message: 'No available copies found for this book.',
            statusCode: 422,
          );
        }
        final best = parsed.firstWhere(
          (c) => !c.isDamaged,
          orElse: () => parsed.first,
        );
        targetCopyId = best.id;
      }

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.borrow,
        data: {'book_copy_id': targetCopyId},
      );
      return BorrowedLoanResult.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Book> createBook({
    required String title,
    required String authors,
    required int categoryId,
    String? isbn,
    String? description,
    String? googleBookId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.books,
        data: {
          'title': title.trim(),
          'authors': authors.trim(),
          'category_id': categoryId,
          if (isbn != null && isbn.trim().isNotEmpty) 'isbn': isbn.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (googleBookId != null && googleBookId.trim().isNotEmpty)
            'google_book_id': googleBookId.trim(),
        },
      );
      return Book.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Book> updateBook({
    required int id,
    required String title,
    required String authors,
    required int categoryId,
    String? isbn,
    String? description,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        ApiConstants.bookById(id),
        data: {
          'title': title.trim(),
          'authors': authors.trim(),
          'category_id': categoryId,
          'isbn': (isbn != null && isbn.trim().isNotEmpty) ? isbn.trim() : null,
          'description': (description != null && description.trim().isNotEmpty)
              ? description.trim()
              : null,
        },
      );
      return Book.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteBook(int id) async {
    try {
      await _dio.delete<void>(ApiConstants.bookById(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Categories CRUD
  // ---------------------------------------------------------------------------

  Future<List<Category>> getCategories() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.categories);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(Category.fromJson)
            .toList();
      }
      if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map(Category.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Category> createCategory(String name) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.categories,
        data: {'name': name.trim()},
      );
      return Category.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Category> updateCategory(int id, String name) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        ApiConstants.categoryById(id),
        data: {'name': name.trim()},
      );
      return Category.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      await _dio.delete<void>(ApiConstants.categoryById(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Google Books Search, Detail & Import
  // ---------------------------------------------------------------------------

  Future<GoogleBooksSearchResult> searchGoogleBooks({
    required String query,
    int maxResults = 15,
    int startIndex = 0,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.googleBooksSearch,
        queryParameters: {
          'q': query.trim(),
          'max_results': maxResults,
          'start_index': startIndex,
        },
      );
      return GoogleBooksSearchResult.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<GoogleBookVolume> getGoogleBookVolume(String googleBookId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.googleBookById(googleBookId),
      );
      return GoogleBookVolume.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Book> importGoogleBook({
    required String googleBookId,
    int? categoryId,
    int copiesCount = 1,
    String condition = 'new',
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.googleBooksImport,
        data: {
          'google_book_id': googleBookId,
          'category_id': ?categoryId,
          'copies_count': copiesCount,
          'condition': condition,
        },
      );
      final data = response.data ?? const {};
      final bookJson = data['book'] is Map<String, dynamic>
          ? data['book'] as Map<String, dynamic>
          : data;
      return Book.fromJson(bookJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // AI Book Summary (used on Book Detail)
  // ---------------------------------------------------------------------------

  Future<BookAiSummary> summarizeBook(int bookId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.aiSummarize(bookId),
      );
      return BookAiSummary.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
