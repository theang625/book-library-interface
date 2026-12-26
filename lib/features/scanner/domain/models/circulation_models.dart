import '../../../copies/domain/models/book_copy_model.dart';

enum CirculationMode { borrow, returnBook }

class CirculationMemberModel {
  final int id;
  final String name;
  final String email;
  final bool isActive;
  final int activeLoansCount;

  const CirculationMemberModel({
    required this.id,
    required this.name,
    required this.email,
    this.isActive = true,
    this.activeLoansCount = 0,
  });

  factory CirculationMemberModel.fromJson(Map<String, dynamic> json) {
    return CirculationMemberModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? 'Unknown Member',
      email: json['email']?.toString() ?? '',
      isActive: json['is_active'] == null
          ? true
          : json['is_active'] == true || json['is_active'] == 1,
      activeLoansCount: (json['active_loans_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ActiveCopyLoanModel {
  final int loanId;
  final String borrowerName;
  final String borrowerEmail;
  final DateTime borrowedAt;
  final DateTime dueAt;

  const ActiveCopyLoanModel({
    required this.loanId,
    required this.borrowerName,
    required this.borrowerEmail,
    required this.borrowedAt,
    required this.dueAt,
  });

  int get daysOverdue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueAt.year, dueAt.month, dueAt.day);
    final diff = today.difference(due).inDays;
    return diff > 0 ? diff : 0;
  }

  bool get isOverdue => daysOverdue > 0;

  String get formattedBorrowedAt => _fmtDate(borrowedAt);
  String get formattedDueAt => _fmtDate(dueAt);

  static String _fmtDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  factory ActiveCopyLoanModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final borrowed =
        DateTime.tryParse(json['borrowed_at']?.toString() ?? '') ??
        DateTime.now();
    final due =
        DateTime.tryParse(
          (json['due_at'] ?? json['due_date'])?.toString() ?? '',
        ) ??
        borrowed.add(const Duration(days: 14));

    return ActiveCopyLoanModel(
      loanId: (json['id'] as num?)?.toInt() ?? 0,
      borrowerName: user?['name']?.toString() ?? 'Library Member',
      borrowerEmail: user?['email']?.toString() ?? '',
      borrowedAt: borrowed,
      dueAt: due,
    );
  }
}

class ScannedCopyResult {
  final BookCopyItemModel copy;
  final ActiveCopyLoanModel? activeLoan;

  const ScannedCopyResult({required this.copy, this.activeLoan});
}

class CirculationReceipt {
  final int loanId;
  final bool isReturn;
  final String bookTitle;
  final String barcode;
  final String memberName;
  final DateTime? dueAt;
  final String condition;

  const CirculationReceipt({
    required this.loanId,
    required this.isReturn,
    required this.bookTitle,
    required this.barcode,
    required this.memberName,
    this.dueAt,
    required this.condition,
  });

  String get formattedDueAt =>
      dueAt != null ? ActiveCopyLoanModel._fmtDate(dueAt!) : '-';
}
