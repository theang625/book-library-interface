import 'package:material_ui/material_ui.dart';

import '../../../my_loans/domain/models/my_loan_model.dart';

class StaffLoanModel {
  final int id;
  final int userId;
  final String borrowerName;
  final String borrowerEmail;
  final int bookCopyId;
  final String bookTitle;
  final String bookAuthors;
  final String? isbn;
  final String? googleBookId;
  final String barcode;
  final String copyCondition;
  final String? coverUrl;
  final DateTime borrowedAt;
  final DateTime dueAt;
  final DateTime? returnedAt;
  final LoanStatus status;
  final Color coverAccent;

  const StaffLoanModel({
    required this.id,
    required this.userId,
    required this.borrowerName,
    required this.borrowerEmail,
    required this.bookCopyId,
    required this.bookTitle,
    required this.bookAuthors,
    this.isbn,
    this.googleBookId,
    required this.barcode,
    this.copyCondition = 'good',
    this.coverUrl,
    required this.borrowedAt,
    required this.dueAt,
    this.returnedAt,
    required this.status,
    this.coverAccent = const Color(0xFF3F51B5),
  });

  bool get isOverdue => status == LoanStatus.overdue;
  bool get isReturned => status == LoanStatus.returned;
  bool get isBorrowed => status == LoanStatus.borrowed;

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueAt.year, dueAt.month, dueAt.day);
    return due.difference(today).inDays;
  }

  int get daysOverdue => daysRemaining < 0 ? -daysRemaining : 0;

  String get dueLabel {
    if (isReturned) {
      return returnedAt != null
          ? 'Returned ${_formatShortDate(returnedAt!)}'
          : 'Returned';
    }
    if (isOverdue || daysRemaining < 0) {
      final days = daysOverdue == 0 ? 1 : daysOverdue;
      return '$days ${days == 1 ? 'day' : 'days'} overdue';
    }
    if (daysRemaining == 0) return 'Due today';
    if (daysRemaining == 1) return 'Due tomorrow';
    return 'Due in $daysRemaining days';
  }

  String get formattedBorrowedAt => _formatShortDate(borrowedAt);
  String get formattedDueAt => _formatShortDate(dueAt);

  StaffLoanModel copyWith({
    LoanStatus? status,
    DateTime? returnedAt,
    String? copyCondition,
  }) {
    return StaffLoanModel(
      id: id,
      userId: userId,
      borrowerName: borrowerName,
      borrowerEmail: borrowerEmail,
      bookCopyId: bookCopyId,
      bookTitle: bookTitle,
      bookAuthors: bookAuthors,
      isbn: isbn,
      googleBookId: googleBookId,
      barcode: barcode,
      copyCondition: copyCondition ?? this.copyCondition,
      coverUrl: coverUrl,
      borrowedAt: borrowedAt,
      dueAt: dueAt,
      returnedAt: returnedAt ?? this.returnedAt,
      status: status ?? this.status,
      coverAccent: coverAccent,
    );
  }

  static String _formatShortDate(DateTime date) {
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
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  factory StaffLoanModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final bookCopy = json['book_copy'] as Map<String, dynamic>?;
    final book =
        (bookCopy?['book'] ?? json['book']) as Map<String, dynamic>?;

    final rawStatus = (json['status']?.toString() ?? 'borrowed').toLowerCase();
    final parsedBorrowedAt =
        DateTime.tryParse(json['borrowed_at']?.toString() ?? '') ??
        DateTime.now();
    final parsedDueAt =
        DateTime.tryParse(
          (json['due_at'] ?? json['due_date'])?.toString() ?? '',
        ) ??
        parsedBorrowedAt.add(const Duration(days: 14));
    final parsedReturnedAt = json['returned_at'] != null
        ? DateTime.tryParse(json['returned_at'].toString())
        : null;

    LoanStatus status;
    if (rawStatus == 'returned' || parsedReturnedAt != null) {
      status = LoanStatus.returned;
    } else if (rawStatus == 'overdue' ||
        parsedDueAt.isBefore(DateTime.now())) {
      status = LoanStatus.overdue;
    } else {
      status = LoanStatus.borrowed;
    }

    return StaffLoanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      borrowerName: user?['name']?.toString() ?? 'Library Member',
      borrowerEmail: user?['email']?.toString() ?? '',
      bookCopyId: (json['book_copy_id'] as num?)?.toInt() ?? 0,
      bookTitle: book?['title']?.toString() ?? 'Untitled Book',
      bookAuthors: book?['authors']?.toString() ?? 'Unknown Author',
      isbn: book?['isbn']?.toString(),
      googleBookId:
          (book?['google_book_id'] ?? book?['google_id'])?.toString(),
      barcode: bookCopy?['barcode']?.toString() ?? 'LIB-00000000',
      copyCondition: bookCopy?['condition']?.toString() ?? 'good',
      coverUrl:
          book?['cover_url']?.toString() ?? book?['thumbnail']?.toString(),
      borrowedAt: parsedBorrowedAt,
      dueAt: parsedDueAt,
      returnedAt: parsedReturnedAt,
      status: status,
    );
  }
}
