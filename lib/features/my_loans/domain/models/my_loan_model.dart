import 'package:material_ui/material_ui.dart';

enum LoanStatus { borrowed, overdue, returned }

class MyLoanModel {
  final int id;
  final int userId;
  final int bookCopyId;
  final int? bookId;
  final String bookTitle;
  final String bookAuthors;
  final String categoryName;
  final String? isbn;
  final String? googleBookId;
  final String? description;
  final String barcode;
  final String copyCondition;
  final String? coverUrl;
  final String shelfLocation;
  final DateTime borrowedAt;
  final DateTime dueAt;
  final DateTime? returnedAt;
  final LoanStatus status;
  final Color coverAccent;

  const MyLoanModel({
    required this.id,
    required this.userId,
    required this.bookCopyId,
    this.bookId,
    required this.bookTitle,
    required this.bookAuthors,
    required this.categoryName,
    this.isbn,
    this.googleBookId,
    this.description,
    required this.barcode,
    this.copyCondition = 'good',
    this.coverUrl,
    this.shelfLocation = 'Shelf A-14 · Main Wing',
    required this.borrowedAt,
    required this.dueAt,
    this.returnedAt,
    required this.status,
    this.coverAccent = const Color(0xFF3F51B5),
  });

  bool get isOverdue => status == LoanStatus.overdue;
  bool get isReturned => status == LoanStatus.returned;
  bool get isActive => status == LoanStatus.borrowed;

  /// Active loans include both currently borrowed and overdue books
  /// (matching the Figma My Loans "Active" tab behavior, while Overdue also
  /// has its own dedicated filter tab).
  bool get isOngoing => isActive || isOverdue;

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueAt.year, dueAt.month, dueAt.day);
    return due.difference(today).inDays;
  }

  int get daysOverdue => daysRemaining < 0 ? -daysRemaining : 0;

  /// Progress from 0.0 (just borrowed) to 1.0 (due / overdue).
  double get loanProgress {
    if (isReturned || isOverdue) return 1.0;
    final totalDays = dueAt.difference(borrowedAt).inDays;
    if (totalDays <= 0) return 1.0;
    final elapsed = DateTime.now().difference(borrowedAt).inDays;
    return (elapsed / totalDays).clamp(0.05, 1.0);
  }

  String get dueLabel {
    if (isReturned) {
      return returnedAt != null
          ? 'Returned ${_formatShortDate(returnedAt!)}'
          : 'Returned';
    }
    if (isOverdue || daysRemaining < 0) {
      final days = daysOverdue == 0 ? 1 : daysOverdue;
      return 'Overdue $days ${days == 1 ? 'day' : 'days'}';
    }
    if (daysRemaining == 0) return 'Due today';
    if (daysRemaining == 1) return 'Due tomorrow';
    return 'Due in $daysRemaining days';
  }

  String get formattedBorrowedAt => _formatShortDate(borrowedAt);
  String get formattedDueAt => _formatShortDate(dueAt);
  String? get formattedReturnedAt =>
      returnedAt != null ? _formatShortDate(returnedAt!) : null;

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

  factory MyLoanModel.fromJson(Map<String, dynamic> json) {
    final bookCopy = json['book_copy'] as Map<String, dynamic>?;
    final book =
        (bookCopy?['book'] ?? json['book']) as Map<String, dynamic>?;
    final category = book?['category'] as Map<String, dynamic>?;

    final rawStatus = (json['status']?.toString() ?? 'borrowed').toLowerCase();
    final parsedBorrowedAt =
        DateTime.tryParse(json['borrowed_at']?.toString() ?? '') ??
        DateTime.now();
    // Matches both backend Loan.php (`due_at`) and plan doc (`due_date`).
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

    return MyLoanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      bookCopyId: (json['book_copy_id'] as num?)?.toInt() ?? 0,
      bookId: (book?['id'] as num?)?.toInt(),
      bookTitle: book?['title']?.toString() ?? 'Untitled Book',
      bookAuthors: book?['authors']?.toString() ?? 'Unknown Author',
      categoryName: category?['name']?.toString() ?? 'General',
      isbn: book?['isbn']?.toString(),
      googleBookId:
          (book?['google_book_id'] ?? book?['google_id'])?.toString(),
      description: book?['description']?.toString(),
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
