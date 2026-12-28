import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/dio_client.dart';
import '../domain/models/my_loan_model.dart';

final myLoansRepositoryProvider = Provider<MyLoansRepository>((ref) {
  return MyLoansRepository(dio: ref.watch(dioClientProvider));
});

class MyLoansRepository {
  final Dio? dio;

  MyLoansRepository({this.dio});

  /// Fetches member loans from `GET /api/v1/loans/my-loans`.
  /// Falls back to realistic mock loans while the backend loans endpoint
  /// or auth session is not yet wired up.
  Future<List<MyLoanModel>> fetchMyLoans({bool? useMockFallback}) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get('/loans/my-loans');
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? (data['data'] as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(MyLoanModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    // Simulated short network delay so shimmer & pull-to-refresh feel natural.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return _mockLoans();
  }

  List<MyLoanModel> _mockLoans() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      MyLoanModel(
        id: 101,
        userId: 1,
        bookCopyId: 14,
        bookTitle: 'Dune',
        bookAuthors: 'Frank Herbert',
        categoryName: 'Fiction',
        barcode: 'LIB-00001428',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
        shelfLocation: 'Shelf A-14 · Fiction Wing',
        borrowedAt: today.subtract(const Duration(days: 8)),
        dueAt: today.add(const Duration(days: 6)),
        status: LoanStatus.borrowed,
        coverAccent: const Color(0xFF3F51B5),
      ),
      MyLoanModel(
        id: 102,
        userId: 1,
        bookCopyId: 27,
        bookTitle: 'Atomic Habits',
        bookAuthors: 'James Clear',
        categoryName: 'Self-Help',
        barcode: 'LIB-00002091',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        shelfLocation: 'Shelf B-04 · Growth Wing',
        borrowedAt: today.subtract(const Duration(days: 17)),
        dueAt: today.subtract(const Duration(days: 3)),
        status: LoanStatus.overdue,
        coverAccent: const Color(0xFFC62828),
      ),
      MyLoanModel(
        id: 103,
        userId: 1,
        bookCopyId: 35,
        bookTitle: 'Clean Code',
        bookAuthors: 'Robert C. Martin',
        categoryName: 'Technology',
        barcode: 'LIB-00003104',
        copyCondition: 'new',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
        shelfLocation: 'Shelf C-02 · CS Wing',
        borrowedAt: today.subtract(const Duration(days: 3)),
        dueAt: today.add(const Duration(days: 11)),
        status: LoanStatus.borrowed,
        coverAccent: const Color(0xFF0F766E),
      ),
      MyLoanModel(
        id: 104,
        userId: 1,
        bookCopyId: 42,
        bookTitle: 'Project Hail Mary',
        bookAuthors: 'Andy Weir',
        categoryName: 'Science',
        barcode: 'LIB-00004819',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780593135204-M.jpg',
        shelfLocation: 'Shelf A-18 · Sci-Fi Wing',
        borrowedAt: today.subtract(const Duration(days: 32)),
        dueAt: today.subtract(const Duration(days: 18)),
        returnedAt: today.subtract(const Duration(days: 20)),
        status: LoanStatus.returned,
        coverAccent: const Color(0xFF2E7D32),
      ),
      MyLoanModel(
        id: 105,
        userId: 1,
        bookCopyId: 58,
        bookTitle: 'Designing Data-Intensive Applications',
        bookAuthors: 'Martin Kleppmann',
        categoryName: 'Technology',
        barcode: 'LIB-00005512',
        copyCondition: 'fair',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-M.jpg',
        shelfLocation: 'Shelf C-09 · CS Wing',
        borrowedAt: today.subtract(const Duration(days: 50)),
        dueAt: today.subtract(const Duration(days: 36)),
        returnedAt: today.subtract(const Duration(days: 37)),
        status: LoanStatus.returned,
        coverAccent: const Color(0xFF5E35B1),
      ),
    ];
  }
}
