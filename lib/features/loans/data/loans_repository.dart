import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/dio_client.dart';
import '../../my_loans/domain/models/my_loan_model.dart';
import '../domain/models/staff_loan_model.dart';

final loansRepositoryProvider = Provider<LoansRepository>((ref) {
  return LoansRepository(dio: ref.watch(dioClientProvider));
});

class LoansRepository {
  final Dio? dio;
  static List<StaffLoanModel>? _sharedMockStore;

  LoansRepository({this.dio});

  /// Resets the shared mock store (useful for automated tests).
  static void resetMockStore() {
    _sharedMockStore = null;
  }

  /// Fetches staff loan ledger from `GET /api/v1/loans` (or `/loans/overdue`).
  /// Falls back to an in-memory mock list so staff workflows can be tested
  /// immediately before backend loan routes are deployed.
  Future<List<StaffLoanModel>> fetchLoans({
    String? status,
    String? search,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final endpoint = status == 'overdue' ? '/loans/overdue' : '/loans';
        final response = await dio!.get(
          endpoint,
          queryParameters: {
            if (status != null && status.isNotEmpty && status != 'overdue')
              'status': status,
            if (search != null && search.trim().isNotEmpty)
              'search': search.trim(),
          },
        );
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? (data['data'] as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(StaffLoanModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 350));
    _sharedMockStore ??= _seedMockLoans();
    return List<StaffLoanModel>.from(_sharedMockStore!);
  }

  /// Marks an active or overdue loan as returned via `POST /api/v1/loans/{id}/return`.
  Future<StaffLoanModel> markReturned(
    StaffLoanModel loan, {
    String? condition,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.post(
          '/loans/${loan.id}/return',
          data: {
            'condition': ?condition,
          },
        );
        final data = response.data;
        if (data is Map<String, dynamic>) {
          final payload = data['data'] is Map<String, dynamic>
              ? data['data'] as Map<String, dynamic>
              : data;
          return StaffLoanModel.fromJson(payload);
        }
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 350));
    final updated = loan.copyWith(
      status: LoanStatus.returned,
      returnedAt: DateTime.now(),
      copyCondition: condition ?? loan.copyCondition,
    );

    if (_sharedMockStore != null) {
      final index = _sharedMockStore!.indexWhere((item) => item.id == loan.id);
      if (index != -1) {
        _sharedMockStore![index] = updated;
      }
    }
    return updated;
  }

  List<StaffLoanModel> _seedMockLoans() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      StaffLoanModel(
        id: 201,
        userId: 12,
        borrowerName: 'Sokha Chan',
        borrowerEmail: 'sokha.chan@rupp.edu.kh',
        bookCopyId: 27,
        bookTitle: 'Atomic Habits',
        bookAuthors: 'James Clear',
        barcode: 'LIB-00002091',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        borrowedAt: today.subtract(const Duration(days: 19)),
        dueAt: today.subtract(const Duration(days: 5)),
        status: LoanStatus.overdue,
        coverAccent: const Color(0xFFC62828),
      ),
      StaffLoanModel(
        id: 202,
        userId: 15,
        borrowerName: 'Maya Lin',
        borrowerEmail: 'maya@libraryhub.org',
        bookCopyId: 14,
        bookTitle: 'Dune',
        bookAuthors: 'Frank Herbert',
        barcode: 'LIB-00001428',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
        borrowedAt: today.subtract(const Duration(days: 8)),
        dueAt: today.add(const Duration(days: 6)),
        status: LoanStatus.borrowed,
        coverAccent: const Color(0xFF3F51B5),
      ),
      StaffLoanModel(
        id: 203,
        userId: 19,
        borrowerName: 'Vannak Kim',
        borrowerEmail: 'vannak.kim@rupp.edu.kh',
        bookCopyId: 35,
        bookTitle: 'Clean Code',
        bookAuthors: 'Robert C. Martin',
        barcode: 'LIB-00003104',
        copyCondition: 'new',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
        borrowedAt: today.subtract(const Duration(days: 15)),
        dueAt: today.subtract(const Duration(days: 1)),
        status: LoanStatus.overdue,
        coverAccent: const Color(0xFF0F766E),
      ),
      StaffLoanModel(
        id: 204,
        userId: 22,
        borrowerName: 'Dara Nhim',
        borrowerEmail: 'dara@libraryhub.org',
        bookCopyId: 42,
        bookTitle: 'Project Hail Mary',
        bookAuthors: 'Andy Weir',
        barcode: 'LIB-00004819',
        copyCondition: 'good',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780593135204-M.jpg',
        borrowedAt: today.subtract(const Duration(days: 2)),
        dueAt: today.add(const Duration(days: 12)),
        status: LoanStatus.borrowed,
        coverAccent: const Color(0xFF2E7D32),
      ),
      StaffLoanModel(
        id: 205,
        userId: 8,
        borrowerName: 'Theang Chhun',
        borrowerEmail: 'theang@libraryhub.org',
        bookCopyId: 58,
        bookTitle: 'Designing Data-Intensive Applications',
        bookAuthors: 'Martin Kleppmann',
        barcode: 'LIB-00005512',
        copyCondition: 'fair',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-M.jpg',
        borrowedAt: today.subtract(const Duration(days: 24)),
        dueAt: today.subtract(const Duration(days: 10)),
        returnedAt: today.subtract(const Duration(days: 11)),
        status: LoanStatus.returned,
        coverAccent: const Color(0xFF5E35B1),
      ),
    ];
  }
}
