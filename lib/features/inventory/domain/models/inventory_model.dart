import 'package:material_ui/material_ui.dart';

class InventorySummaryModel {
  final int totalBooks;
  final int totalCopies;
  final int availableCopies;
  final int borrowedCopies;
  final int damagedCopies;
  final int newCount;
  final int goodCount;
  final int fairCount;

  const InventorySummaryModel({
    required this.totalBooks,
    required this.totalCopies,
    required this.availableCopies,
    required this.borrowedCopies,
    required this.damagedCopies,
    required this.newCount,
    required this.goodCount,
    required this.fairCount,
  });

  double get availabilityPercent =>
      totalCopies == 0 ? 0 : (availableCopies / totalCopies).clamp(0.0, 1.0);

  factory InventorySummaryModel.fromJson(Map<String, dynamic> json) {
    final conditions =
        (json['condition_breakdown'] ?? json['conditions'])
            as Map<String, dynamic>?;
    return InventorySummaryModel(
      totalBooks: (json['total_books'] as num?)?.toInt() ?? 0,
      totalCopies: (json['total_copies'] as num?)?.toInt() ?? 0,
      availableCopies: (json['available_copies'] as num?)?.toInt() ?? 0,
      borrowedCopies: (json['borrowed_copies'] as num?)?.toInt() ?? 0,
      damagedCopies:
          (json['damaged_copies'] as num?)?.toInt() ??
          (conditions?['damaged'] as num?)?.toInt() ??
          0,
      newCount: (conditions?['new'] as num?)?.toInt() ?? 0,
      goodCount: (conditions?['good'] as num?)?.toInt() ?? 0,
      fairCount: (conditions?['fair'] as num?)?.toInt() ?? 0,
    );
  }
}

class InventoryCopyItem {
  final int id;
  final String barcode;
  final String condition; // new | good | fair | damaged
  final String status; // available | borrowed

  const InventoryCopyItem({
    required this.id,
    required this.barcode,
    required this.condition,
    required this.status,
  });

  bool get isAvailable => status.toLowerCase() == 'available';
  bool get isDamaged => condition.toLowerCase() == 'damaged';

  factory InventoryCopyItem.fromJson(Map<String, dynamic> json) {
    return InventoryCopyItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      barcode: json['barcode']?.toString() ?? 'LIB-00000000',
      condition: (json['condition']?.toString() ?? 'good').toLowerCase(),
      status: (json['status']?.toString() ?? 'available').toLowerCase(),
    );
  }
}

class BookInventoryModel {
  final int bookId;
  final String title;
  final String authors;
  final String? isbn;
  final String? googleBookId;
  final String categoryName;
  final String? coverUrl;
  final Color coverAccent;
  final int totalCopies;
  final int availableCopies;
  final int borrowedCopies;
  final int damagedCopies;
  final List<InventoryCopyItem> copies;

  const BookInventoryModel({
    required this.bookId,
    required this.title,
    required this.authors,
    this.isbn,
    this.googleBookId,
    required this.categoryName,
    this.coverUrl,
    this.coverAccent = const Color(0xFF3F51B5),
    required this.totalCopies,
    required this.availableCopies,
    required this.borrowedCopies,
    required this.damagedCopies,
    this.copies = const [],
  });

  double get availabilityRatio =>
      totalCopies == 0 ? 0.0 : (availableCopies / totalCopies).clamp(0.0, 1.0);

  bool get isOutOfStock => availableCopies == 0;
  bool get isLowStock => availableCopies > 0 && availableCopies <= 1;
  bool get hasDamaged => damagedCopies > 0;

  factory BookInventoryModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>?;
    final rawCopies = (json['copies'] ?? json['book_copies']) as List<dynamic>?;
    final parsedCopies = (rawCopies ?? [])
        .whereType<Map<String, dynamic>>()
        .map(InventoryCopyItem.fromJson)
        .toList();

    final total =
        (json['total_copies'] as num?)?.toInt() ??
        (json['copies_count'] as num?)?.toInt() ??
        parsedCopies.length;
    final available =
        (json['available_copies'] as num?)?.toInt() ??
        (json['available_copies_count'] as num?)?.toInt() ??
        parsedCopies.where((c) => c.isAvailable).length;
    final borrowed =
        (json['borrowed_copies'] as num?)?.toInt() ??
        (total - available).clamp(0, total);
    final damaged =
        (json['damaged_copies'] as num?)?.toInt() ??
        parsedCopies.where((c) => c.isDamaged).length;

    return BookInventoryModel(
      bookId: (json['id'] ?? json['book_id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? 'Untitled Book',
      authors: json['authors']?.toString() ?? 'Unknown Author',
      isbn: json['isbn']?.toString(),
      googleBookId:
          (json['google_book_id'] ?? json['google_id'])?.toString(),
      categoryName: category?['name']?.toString() ?? 'General',
      coverUrl:
          json['cover_url']?.toString() ?? json['thumbnail']?.toString(),
      totalCopies: total,
      availableCopies: available,
      borrowedCopies: borrowed,
      damagedCopies: damaged,
      copies: parsedCopies,
    );
  }
}
