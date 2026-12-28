import 'package:material_ui/material_ui.dart';

class BookOptionModel {
  final int id;
  final String title;
  final String authors;
  final String? isbn;
  final String? coverUrl;
  final Color coverAccent;

  const BookOptionModel({
    required this.id,
    required this.title,
    required this.authors,
    this.isbn,
    this.coverUrl,
    this.coverAccent = const Color(0xFF3F51B5),
  });

  factory BookOptionModel.fromJson(Map<String, dynamic> json) {
    return BookOptionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? 'Untitled Book',
      authors: json['authors']?.toString() ?? 'Unknown Author',
      isbn: json['isbn']?.toString(),
      coverUrl:
          json['cover_url']?.toString() ?? json['thumbnail']?.toString(),
    );
  }
}

class BookCopyItemModel {
  final int id;
  final int bookId;
  final String bookTitle;
  final String bookAuthors;
  final String? isbn;
  final String? googleBookId;
  final String? coverUrl;
  final Color coverAccent;
  final String barcode; // Format: LIB-XXXXXXXX
  final String condition; // new | good | fair | damaged
  final String status; // available | borrowed
  final DateTime createdAt;

  const BookCopyItemModel({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthors,
    this.isbn,
    this.googleBookId,
    this.coverUrl,
    this.coverAccent = const Color(0xFF3F51B5),
    required this.barcode,
    required this.condition,
    required this.status,
    required this.createdAt,
  });

  bool get isAvailable => status.toLowerCase() == 'available';
  bool get isBorrowed => status.toLowerCase() == 'borrowed';
  bool get isDamaged => condition.toLowerCase() == 'damaged';

  String get conditionLabel =>
      condition.isEmpty ? 'Good' : condition[0].toUpperCase() + condition.substring(1);

  BookCopyItemModel copyWith({
    String? condition,
    String? status,
  }) {
    return BookCopyItemModel(
      id: id,
      bookId: bookId,
      bookTitle: bookTitle,
      bookAuthors: bookAuthors,
      isbn: isbn,
      googleBookId: googleBookId,
      coverUrl: coverUrl,
      coverAccent: coverAccent,
      barcode: barcode,
      condition: condition ?? this.condition,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  factory BookCopyItemModel.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>?;
    return BookCopyItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      bookId: (json['book_id'] as num?)?.toInt() ?? (book?['id'] as num?)?.toInt() ?? 0,
      bookTitle: book?['title']?.toString() ?? json['book_title']?.toString() ?? 'Untitled Book',
      bookAuthors: book?['authors']?.toString() ?? 'Unknown Author',
      isbn: book?['isbn']?.toString() ?? json['isbn']?.toString(),
      googleBookId:
          (book?['google_book_id'] ?? book?['google_id'])?.toString(),
      coverUrl: book?['cover_url']?.toString() ?? book?['thumbnail']?.toString(),
      barcode: json['barcode']?.toString() ?? 'LIB-00000000',
      condition: (json['condition']?.toString() ?? 'good').toLowerCase(),
      status: (json['status']?.toString() ?? 'available').toLowerCase(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
