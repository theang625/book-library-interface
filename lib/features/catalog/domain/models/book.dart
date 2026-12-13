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
    this.category,
    this.totalCopies,
    this.availableCopies,
    this.borrowedCopies,
    this.createdAt,
  });

  final int id;
  final int categoryId;
  final String title;
  final String authors;
  final String? description;
  final String? isbn;
  final String? googleBookId;
  final Category? category;
  final int? totalCopies;
  final int? availableCopies;
  final int? borrowedCopies;
  final DateTime? createdAt;

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: (json['id'] as num).toInt(),
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      authors: (json['authors'] ?? '').toString(),
      description: json['description']?.toString(),
      isbn: json['isbn']?.toString(),
      googleBookId:
          json['google_book_id']?.toString() ?? json['google_id']?.toString(),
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
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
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

class BookInventory {
  const BookInventory({
    required this.totalCopies,
    required this.availableCopies,
    required this.borrowedCopies,
    this.conditionBreakdown = const {},
  });

  final int totalCopies;
  final int availableCopies;
  final int borrowedCopies;
  final Map<String, int> conditionBreakdown;

  bool get isAvailable => availableCopies > 0;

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
    return BookInventory(
      totalCopies: (inv['total_copies'] as num?)?.toInt() ?? 0,
      availableCopies: (inv['available_copies'] as num?)?.toInt() ?? 0,
      borrowedCopies: (inv['borrowed_copies'] as num?)?.toInt() ?? 0,
      conditionBreakdown: breakdown,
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
