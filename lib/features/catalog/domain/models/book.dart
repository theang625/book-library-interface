import 'category.dart';

class Book {
  const Book({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.authors,
    this.description,
    this.isbn,
    this.googleBookId,
    this.coverUrl,
    this.pdfUrl,
    this.category,
    this.totalCopies,
    this.availableCopies,
    this.borrowedCopies,
    this.loansCount,
    this.createdAt,
  });

  final int id;
  final int categoryId;
  final String title;
  final String authors;
  final String? description;
  final String? isbn;
  final String? googleBookId;
  final String? coverUrl;
  final String? pdfUrl;
  final Category? category;
  final int? totalCopies;
  final int? availableCopies;
  final int? borrowedCopies;
  final int? loansCount;
  final DateTime? createdAt;

  String get uniqueKey => id > 0 ? 'book_$id' : 'book_${isbn ?? title}';

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      authors: (json['authors'] ?? '').toString(),
      description:
          json['description']?.toString() ?? json['desciption']?.toString(),
      isbn: json['isbn']?.toString(),
      googleBookId:
          json['google_book_id']?.toString() ?? json['google_id']?.toString(),
      coverUrl:
          json['cover_url']?.toString() ?? json['thumbnail']?.toString(),
      pdfUrl: json['pdf_url']?.toString() ?? json['ebook_url']?.toString(),
      category: json['category'] is Map<String, dynamic>
          ? Category.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      totalCopies: json['total_copies'] is num
          ? (json['total_copies'] as num).toInt()
          : null,
      availableCopies: json['available_copies'] is num
          ? (json['available_copies'] as num).toInt()
          : null,
      borrowedCopies: json['borrowed_copies'] is num
          ? (json['borrowed_copies'] as num).toInt()
          : null,
      loansCount: json['loans_count'] is num
          ? (json['loans_count'] as num).toInt()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category_id': categoryId,
      'title': title,
      'authors': authors,
      'description': description,
      'isbn': isbn,
      'google_book_id': googleBookId,
      'cover_url': coverUrl,
      'pdf_url': pdfUrl,
      if (category != null)
        'category': {'id': category!.id, 'name': category!.name},
      'total_copies': totalCopies,
      'available_copies': availableCopies,
      'borrowed_copies': borrowedCopies,
      'loans_count': loansCount,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

class PaginatedBooks {
  const PaginatedBooks({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Book> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory PaginatedBooks.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final items = rawData is List
        ? rawData
            .whereType<Map<String, dynamic>>()
            .map(Book.fromJson)
            .toList()
        : <Book>[];
    return PaginatedBooks(
      items: items,
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }
}

class BookInventoryCopy {
  const BookInventoryCopy({
    required this.id,
    required this.barcode,
    this.condition = 'good',
    this.isAvailable = true,
  });

  final int id;
  final String barcode;
  final String condition;
  final bool isAvailable;

  bool get isDamaged => condition.toLowerCase() == 'damaged';

  factory BookInventoryCopy.fromJson(Map<String, dynamic> json) {
    final rawAvail = json['is_available'];
    final statusStr = (json['status'] ?? '').toString().toLowerCase();
    final bool available;
    if (rawAvail is bool) {
      available = rawAvail;
    } else if (rawAvail is num) {
      available = rawAvail != 0;
    } else if (statusStr.isNotEmpty) {
      available = statusStr == 'available';
    } else {
      available = json['active_loan'] == null;
    }

    return BookInventoryCopy(
      id: (json['id'] as num?)?.toInt() ?? 0,
      barcode: (json['barcode'] ?? '').toString(),
      condition: (json['condition'] ?? 'good').toString(),
      isAvailable: available,
    );
  }
}

class BookInventory {
  const BookInventory({
    required this.totalCopies,
    required this.availableCopies,
    required this.borrowedCopies,
    this.conditionBreakdown = const {},
    this.copies = const [],
  });

  final int totalCopies;
  final int availableCopies;
  final int borrowedCopies;
  final Map<String, int> conditionBreakdown;
  final List<BookInventoryCopy> copies;

  bool get isAvailable => availableCopies > 0;

  List<BookInventoryCopy> get availableCopyItems =>
      copies.where((c) => c.isAvailable && c.id > 0).toList();

  BookInventoryCopy? get firstBorrowableCopy {
    final avail = availableCopyItems;
    if (avail.isEmpty) return null;
    return avail.firstWhere((c) => !c.isDamaged, orElse: () => avail.first);
  }

  factory BookInventory.fromJson(Map<String, dynamic> json) {
    final inv = json['inventory'] is Map<String, dynamic>
        ? json['inventory'] as Map<String, dynamic>
        : json;
    final breakdown = <String, int>{};
    final rawBreakdown = inv['condition_breakdown'];
    if (rawBreakdown is Map) {
      rawBreakdown.forEach((key, value) {
        if (value is num) {
          breakdown[key.toString()] = value.toInt();
        }
      });
    }
    final rawCopies = json['copies'];
    final parsedCopies = rawCopies is List
        ? rawCopies
            .whereType<Map<String, dynamic>>()
            .map(BookInventoryCopy.fromJson)
            .toList()
        : const <BookInventoryCopy>[];

    return BookInventory(
      totalCopies: (inv['total_copies'] as num?)?.toInt() ?? 0,
      availableCopies: (inv['available_copies'] as num?)?.toInt() ?? 0,
      borrowedCopies: (inv['borrowed_copies'] as num?)?.toInt() ?? 0,
      conditionBreakdown: breakdown,
      copies: parsedCopies,
    );
  }
}

class BorrowedLoanResult {
  const BorrowedLoanResult({
    required this.loanId,
    required this.message,
    this.barcode,
    this.dueAt,
  });

  final int loanId;
  final String message;
  final String? barcode;
  final DateTime? dueAt;

  factory BorrowedLoanResult.fromJson(Map<String, dynamic> json) {
    final loan = json['loan'] is Map<String, dynamic>
        ? json['loan'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json);
    final copyMap = loan['book_copy'] is Map<String, dynamic>
        ? loan['book_copy'] as Map<String, dynamic>
        : null;
    return BorrowedLoanResult(
      loanId: (loan['id'] as num?)?.toInt() ?? 0,
      message: (json['message'] ?? 'Book borrowed successfully.').toString(),
      barcode: copyMap?['barcode']?.toString(),
      dueAt: DateTime.tryParse(
        (loan['due_at'] ?? loan['due_date'] ?? '').toString(),
      ),
    );
  }
}

class BookAiSummary {
  const BookAiSummary({
    required this.bookId,
    required this.title,
    required this.synopsis,
    required this.keyThemes,
    this.targetAudience,
    this.difficultyLevel,
  });

  final int bookId;
  final String title;
  final String synopsis;
  final List<String> keyThemes;
  final String? targetAudience;
  final String? difficultyLevel;

  factory BookAiSummary.fromJson(Map<String, dynamic> json) {
    final rawThemes = json['key_themes'];
    return BookAiSummary(
      bookId: (json['book_id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      synopsis: (json['synopsis'] ?? '').toString(),
      keyThemes: rawThemes is List
          ? rawThemes.map((e) => e.toString()).toList()
          : const [],
      targetAudience: json['target_audience']?.toString(),
      difficultyLevel: json['difficulty_level']?.toString(),
    );
  }
}
