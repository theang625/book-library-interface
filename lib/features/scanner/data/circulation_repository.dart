import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/dio_client.dart';
import '../../copies/data/book_copies_repository.dart';
import '../../copies/domain/models/book_copy_model.dart';
import '../domain/models/circulation_models.dart';

final circulationRepositoryProvider = Provider<CirculationRepository>((ref) {
  return CirculationRepository(
    dio: ref.watch(dioClientProvider),
    copiesRepository: ref.watch(bookCopiesRepositoryProvider),
  );
});

class CirculationRepository {
  final Dio? dio;
  final BookCopiesRepository? copiesRepository;
  static Map<String, ScannedCopyResult>? _sharedMockCatalog;
  static int _sharedNextLoanId = 500;

  CirculationRepository({this.dio, this.copiesRepository});

  /// Resets the shared mock catalog (useful for automated tests).
  static void resetMockStore() {
    _sharedMockCatalog = null;
    _sharedNextLoanId = 500;
  }

  BookCopiesRepository get _effectiveCopiesRepo =>
      copiesRepository ?? BookCopiesRepository();

  /// Returns a live status hint for quick-test barcodes (updates after borrow/return).
  String getQuickStatusHint(String barcode) {
    final normalized = barcode.trim().toUpperCase();
    _sharedMockCatalog ??= _seedMockCatalog();
    final item = _sharedMockCatalog![normalized];
    if (item == null) return 'Unknown';
    if (item.activeLoan?.isOverdue == true) return 'Overdue';
    if (item.copy.isBorrowed) return 'Borrowed';
    if (item.copy.isDamaged) return 'Damaged';
    return 'Available';
  }

  /// Looks up a physical copy by barcode via `GET /api/v1/book-copies/barcode/{barcode}`.
  /// Returns `null` if barcode is not found (`404`).
  Future<ScannedCopyResult?> lookupByBarcode(
    String rawBarcode, {
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    final normalized = rawBarcode.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    if (dio != null) {
      try {
        final response = await dio!.get('/book-copies/barcode/$normalized');
        final data = response.data;
        final payload = data is Map<String, dynamic>
            ? (data['data'] is Map<String, dynamic>
                  ? data['data'] as Map<String, dynamic>
                  : data)
            : <String, dynamic>{};
        final copy = BookCopyItemModel.fromJson(payload);

        ActiveCopyLoanModel? activeLoan;
        if (payload['active_loan'] is Map<String, dynamic>) {
          activeLoan = ActiveCopyLoanModel.fromJson(
            payload['active_loan'] as Map<String, dynamic>,
          );
        } else if (copy.isBorrowed) {
          // Fetch active loan if backend doesn't inline it
          final loanRes = await dio!.get(
            '/loans',
            queryParameters: {'search': normalized, 'status': 'borrowed'},
          );
          final loanData = loanRes.data;
          final list = loanData is Map<String, dynamic>
              ? (loanData['data'] as List<dynamic>? ?? [])
              : (loanData as List<dynamic>? ?? []);
          if (list.isNotEmpty && list.first is Map<String, dynamic>) {
            activeLoan = ActiveCopyLoanModel.fromJson(
              list.first as Map<String, dynamic>,
            );
          }
        }

        return ScannedCopyResult(copy: copy, activeLoan: activeLoan);
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) return null;
        if (!fallback) rethrow;
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 350));
    _sharedMockCatalog ??= _seedMockCatalog();
    final existing = _sharedMockCatalog![normalized];
    if (existing != null) return existing;

    // Also find newly added copies created in BookCopiesScreen
    final createdCopy = _effectiveCopiesRepo.findCachedByBarcode(normalized);
    if (createdCopy != null) {
      final result = ScannedCopyResult(copy: createdCopy);
      _sharedMockCatalog![normalized] = result;
      return result;
    }
    return null;
  }

  /// Searches library members via `GET /api/v1/users?search=...`.
  Future<List<CirculationMemberModel>> searchMembers(
    String query, {
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.get(
          '/users',
          queryParameters: {
            if (query.trim().isNotEmpty) 'search': query.trim(),
          },
        );
        final data = response.data;
        final rawList = data is Map<String, dynamic>
            ? (data['data'] as List<dynamic>? ?? [])
            : (data as List<dynamic>? ?? []);
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(CirculationMemberModel.fromJson)
            .toList();
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _mockMembers;
    return _mockMembers
        .where(
          (m) =>
              m.name.toLowerCase().contains(q) ||
              m.email.toLowerCase().contains(q),
        )
        .toList();
  }

  /// Issues a loan via `POST /api/v1/loans` (`book_copy_id`, `user_id`).
  Future<CirculationReceipt> borrowCopy({
    required BookCopyItemModel copy,
    required CirculationMemberModel member,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    if (dio != null) {
      try {
        final response = await dio!.post(
          '/loans',
          data: {'book_copy_id': copy.id, 'user_id': member.id},
        );
        final data = response.data;
        final map = data is Map<String, dynamic>
            ? (data['data'] is Map<String, dynamic>
                  ? data['data'] as Map<String, dynamic>
                  : data)
            : <String, dynamic>{};
        return CirculationReceipt(
          loanId: (map['id'] as num?)?.toInt() ?? 0,
          isReturn: false,
          bookTitle: copy.bookTitle,
          barcode: copy.barcode,
          memberName: member.name,
          dueAt:
              DateTime.tryParse(
                (map['due_at'] ?? map['due_date'])?.toString() ?? '',
              ) ??
              DateTime.now().add(const Duration(days: 14)),
          condition: copy.condition,
        );
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 400));
    _sharedNextLoanId++;
    final now = DateTime.now();
    final due = now.add(const Duration(days: 14));

    _sharedMockCatalog ??= _seedMockCatalog();
    _sharedMockCatalog![copy.barcode] = ScannedCopyResult(
      copy: copy.copyWith(status: 'borrowed'),
      activeLoan: ActiveCopyLoanModel(
        loanId: _sharedNextLoanId,
        borrowerName: member.name,
        borrowerEmail: member.email,
        borrowedAt: now,
        dueAt: due,
      ),
    );
    _effectiveCopiesRepo.updateCachedCopy(copy.barcode, status: 'borrowed');

    return CirculationReceipt(
      loanId: _sharedNextLoanId,
      isReturn: false,
      bookTitle: copy.bookTitle,
      barcode: copy.barcode,
      memberName: member.name,
      dueAt: due,
      condition: copy.condition,
    );
  }

  /// Checks in a returned copy via `POST /api/v1/loans/{id}/return`.
  Future<CirculationReceipt> returnCopy({
    required ScannedCopyResult scanned,
    required String condition,
    bool? useMockFallback,
  }) async {
    final fallback = useMockFallback ?? (dio == null);
    final loan = scanned.activeLoan;
    if (dio != null && loan != null) {
      try {
        await dio!.post(
          '/loans/${loan.loanId}/return',
          data: {'condition': condition},
        );
        return CirculationReceipt(
          loanId: loan.loanId,
          isReturn: true,
          bookTitle: scanned.copy.bookTitle,
          barcode: scanned.copy.barcode,
          memberName: loan.borrowerName,
          condition: condition,
        );
      } catch (_) {
        if (!fallback) rethrow;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 400));
    _sharedMockCatalog ??= _seedMockCatalog();
    _sharedMockCatalog![scanned.copy.barcode] = ScannedCopyResult(
      copy: scanned.copy.copyWith(status: 'available', condition: condition),
      activeLoan: null,
    );
    _effectiveCopiesRepo.updateCachedCopy(
      scanned.copy.barcode,
      status: 'available',
      condition: condition,
    );

    return CirculationReceipt(
      loanId: loan?.loanId ?? 0,
      isReturn: true,
      bookTitle: scanned.copy.bookTitle,
      barcode: scanned.copy.barcode,
      memberName: loan?.borrowerName ?? 'Member',
      condition: condition,
    );
  }

  static const List<CirculationMemberModel> _mockMembers = [
    CirculationMemberModel(
      id: 15,
      name: 'Maya Lin',
      email: 'maya@libraryhub.org',
      activeLoansCount: 2,
    ),
    CirculationMemberModel(
      id: 12,
      name: 'Sokha Chan',
      email: 'sokha.chan@rupp.edu.kh',
      activeLoansCount: 1,
    ),
    CirculationMemberModel(
      id: 19,
      name: 'Vannak Kim',
      email: 'vannak.kim@rupp.edu.kh',
      activeLoansCount: 0,
    ),
    CirculationMemberModel(
      id: 22,
      name: 'Dara Nhim',
      email: 'dara@libraryhub.org',
      activeLoansCount: 1,
    ),
    CirculationMemberModel(
      id: 30,
      name: 'Inactive Student',
      email: 'inactive@rupp.edu.kh',
      isActive: false,
      activeLoansCount: 0,
    ),
  ];

  Map<String, ScannedCopyResult> _seedMockCatalog() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return {
      'LIB-00001425': ScannedCopyResult(
        copy: BookCopyItemModel(
          id: 11,
          bookId: 1,
          bookTitle: 'Dune',
          bookAuthors: 'Frank Herbert',
          coverUrl:
              'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
          coverAccent: const Color(0xFF3F51B5),
          barcode: 'LIB-00001425',
          condition: 'new',
          status: 'available',
          createdAt: today.subtract(const Duration(days: 3)),
        ),
      ),
      'LIB-00003101': ScannedCopyResult(
        copy: BookCopyItemModel(
          id: 31,
          bookId: 3,
          bookTitle: 'Clean Code',
          bookAuthors: 'Robert C. Martin',
          coverUrl:
              'https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg',
          coverAccent: const Color(0xFF0F766E),
          barcode: 'LIB-00003101',
          condition: 'good',
          status: 'available',
          createdAt: today.subtract(const Duration(days: 5)),
        ),
      ),
      'LIB-00001428': ScannedCopyResult(
        copy: BookCopyItemModel(
          id: 14,
          bookId: 1,
          bookTitle: 'Dune',
          bookAuthors: 'Frank Herbert',
          coverUrl:
              'https://covers.openlibrary.org/b/isbn/9780441172719-M.jpg',
          coverAccent: const Color(0xFF3F51B5),
          barcode: 'LIB-00001428',
          condition: 'good',
          status: 'borrowed',
          createdAt: today.subtract(const Duration(days: 15)),
        ),
        activeLoan: ActiveCopyLoanModel(
          loanId: 202,
          borrowerName: 'Maya Lin',
          borrowerEmail: 'maya@libraryhub.org',
          borrowedAt: today.subtract(const Duration(days: 8)),
          dueAt: today.add(const Duration(days: 6)),
        ),
      ),
      'LIB-00002091': ScannedCopyResult(
        copy: BookCopyItemModel(
          id: 23,
          bookId: 2,
          bookTitle: 'Atomic Habits',
          bookAuthors: 'James Clear',
          coverUrl:
              'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
          coverAccent: const Color(0xFFC62828),
          barcode: 'LIB-00002091',
          condition: 'good',
          status: 'borrowed',
          createdAt: today.subtract(const Duration(days: 22)),
        ),
        activeLoan: ActiveCopyLoanModel(
          loanId: 201,
          borrowerName: 'Sokha Chan',
          borrowerEmail: 'sokha.chan@rupp.edu.kh',
          borrowedAt: today.subtract(const Duration(days: 19)),
          dueAt: today.subtract(const Duration(days: 5)),
        ),
      ),
      'LIB-00002092': ScannedCopyResult(
        copy: BookCopyItemModel(
          id: 24,
          bookId: 2,
          bookTitle: 'Atomic Habits',
          bookAuthors: 'James Clear',
          coverUrl:
              'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
          coverAccent: const Color(0xFFC62828),
          barcode: 'LIB-00002092',
          condition: 'damaged',
          status: 'available',
          createdAt: today.subtract(const Duration(days: 40)),
        ),
      ),
    };
  }
}
