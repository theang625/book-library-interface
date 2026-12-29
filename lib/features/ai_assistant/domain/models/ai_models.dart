import '../../../../core/storage/library_preferences_storage.dart';

enum AiFeedbackType {
  liked('liked', 'Like'),
  disliked('disliked', 'Dislike'),
  notInterested('not_interested', 'Not interested'),
  alreadyRead('already_read', 'Already read');

  const AiFeedbackType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class BookRecommendation {
  const BookRecommendation({
    required this.title,
    required this.author,
    required this.genre,
    required this.reason,
    this.bookId,
    this.googleBookId,
    this.description,
    this.isbn,
    this.coverUrl,
    this.difficultyLevel,
    this.rating,
    this.ratingsCount,
    this.inCatalog = false,
    this.availableCopies,
    this.totalCopies,
    this.learningOrder,
  });

  final int? bookId;
  final String? googleBookId;
  final String title;
  final String author;
  final String genre;
  final String? description;
  final String? isbn;
  final String? coverUrl;
  final String? difficultyLevel;
  final double? rating;
  final int? ratingsCount;
  final String reason;
  final bool inCatalog;
  final int? availableCopies;
  final int? totalCopies;
  final int? learningOrder;

  String get uniqueKey {
    if (bookId != null && bookId! > 0) return 'book_$bookId';
    final cleanIsbn = (isbn ?? '').replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (cleanIsbn.length >= 10) return 'isbn_$cleanIsbn';
    if (googleBookId != null && googleBookId!.trim().isNotEmpty) {
      return 'gb_${googleBookId!.trim()}';
    }
    return 'title_${title.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
  }

  bool get isCatalogBook => bookId != null && bookId! > 0;

  SavedBookEntry toSavedEntry() => SavedBookEntry(
        bookKey: uniqueKey,
        bookId: bookId,
        title: title,
        authors: author,
        isbn: isbn,
        googleBookId: googleBookId,
        categoryName: genre,
        coverUrl: coverUrl,
        description: description,
        savedAt: DateTime.now(),
      );

  BookRecommendation copyWith({
    int? bookId,
    String? googleBookId,
    String? title,
    String? author,
    String? genre,
    String? description,
    String? isbn,
    String? coverUrl,
    String? difficultyLevel,
    double? rating,
    int? ratingsCount,
    String? reason,
    bool? inCatalog,
    int? availableCopies,
    int? totalCopies,
    int? learningOrder,
  }) {
    return BookRecommendation(
      bookId: bookId ?? this.bookId,
      googleBookId: googleBookId ?? this.googleBookId,
      title: title ?? this.title,
      author: author ?? this.author,
      genre: genre ?? this.genre,
      description: description ?? this.description,
      isbn: isbn ?? this.isbn,
      coverUrl: coverUrl ?? this.coverUrl,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      rating: rating ?? this.rating,
      ratingsCount: ratingsCount ?? this.ratingsCount,
      reason: reason ?? this.reason,
      inCatalog: inCatalog ?? this.inCatalog,
      availableCopies: availableCopies ?? this.availableCopies,
      totalCopies: totalCopies ?? this.totalCopies,
      learningOrder: learningOrder ?? this.learningOrder,
    );
  }

  factory BookRecommendation.fromJson(Map<String, dynamic> json) {
    final parsedBookId =
        json['book_id'] is num ? (json['book_id'] as num).toInt() : null;
    final rawRating = json['rating'];
    final rating = rawRating is num ? rawRating.toDouble() : null;
    final rawDesc = json['description']?.toString().trim();
    final rawCover = json['cover_url']?.toString().trim();

    return BookRecommendation(
      bookId: (parsedBookId != null && parsedBookId > 0) ? parsedBookId : null,
      googleBookId: json['google_book_id']?.toString(),
      title: (json['title'] ?? '').toString(),
      author: (json['author'] ?? json['authors'] ?? 'Unknown author').toString(),
      genre: (json['genre'] ?? json['category'] ?? 'General').toString(),
      description: (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc,
      isbn: json['isbn']?.toString(),
      coverUrl: (rawCover == null || rawCover.isEmpty) ? null : rawCover,
      difficultyLevel: json['difficulty_level']?.toString(),
      rating: (rating != null && rating > 0) ? rating : null,
      ratingsCount: json['ratings_count'] is num
          ? (json['ratings_count'] as num).toInt()
          : null,
      reason: (json['reason'] ?? '').toString(),
      inCatalog: json['in_catalog'] == true ||
          (parsedBookId != null && parsedBookId > 0),
      availableCopies: json['available_copies'] is num
          ? (json['available_copies'] as num).toInt()
          : null,
      totalCopies: json['total_copies'] is num
          ? (json['total_copies'] as num).toInt()
          : null,
      learningOrder: json['learning_order'] is num
          ? (json['learning_order'] as num).toInt()
          : null,
    );
  }
}

class RecommendationsResponse {
  const RecommendationsResponse({
    required this.basedOnHistory,
    required this.recommendations,
    this.userId,
    this.mode,
    this.total,
    this.offset = 0,
    this.hasMore = false,
    this.isFromCache = false,
  });

  final int? userId;
  final bool basedOnHistory;
  final String? mode;
  final int? total;
  final int offset;
  final bool hasMore;
  final bool isFromCache;
  final List<BookRecommendation> recommendations;

  RecommendationsResponse copyWith({
    int? userId,
    bool? basedOnHistory,
    String? mode,
    int? total,
    int? offset,
    bool? hasMore,
    bool? isFromCache,
    List<BookRecommendation>? recommendations,
  }) {
    return RecommendationsResponse(
      userId: userId ?? this.userId,
      basedOnHistory: basedOnHistory ?? this.basedOnHistory,
      mode: mode ?? this.mode,
      total: total ?? this.total,
      offset: offset ?? this.offset,
      hasMore: hasMore ?? this.hasMore,
      isFromCache: isFromCache ?? this.isFromCache,
      recommendations: recommendations ?? this.recommendations,
    );
  }

  factory RecommendationsResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['recommendations'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(BookRecommendation.fromJson)
            .where((r) => r.title.trim().isNotEmpty)
            .toList()
        : <BookRecommendation>[];

    return RecommendationsResponse(
      userId: json['user_id'] is num ? (json['user_id'] as num).toInt() : null,
      basedOnHistory: json['based_on_history'] == true,
      mode: json['mode']?.toString(),
      total: json['total'] is num ? (json['total'] as num).toInt() : items.length,
      offset: json['offset'] is num ? (json['offset'] as num).toInt() : 0,
      hasMore: json['has_more'] == true,
      recommendations: items,
    );
  }
}

class MatchedCatalogBook {
  const MatchedCatalogBook({
    required this.id,
    required this.title,
    required this.authors,
    required this.category,
    required this.availableCopies,
    required this.totalCopies,
    this.googleBookId,
    this.description,
    this.isbn,
    this.coverUrl,
    this.difficultyLevel,
    this.rating,
    this.ratingsCount,
    this.reason = '',
    this.inCatalog = false,
    this.learningOrder,
  });

  final int id;
  final String? googleBookId;
  final String title;
  final String authors;
  final String category;
  final String? description;
  final String? isbn;
  final String? coverUrl;
  final String? difficultyLevel;
  final double? rating;
  final int? ratingsCount;
  final String reason;
  final bool inCatalog;
  final int availableCopies;
  final int totalCopies;
  final int? learningOrder;

  bool get isAvailable => availableCopies > 0;

  BookRecommendation toRecommendation() => BookRecommendation(
        bookId: id > 0 ? id : null,
        googleBookId: googleBookId,
        title: title,
        author: authors,
        genre: category,
        description: description,
        isbn: isbn,
        coverUrl: coverUrl,
        difficultyLevel: difficultyLevel,
        rating: rating,
        ratingsCount: ratingsCount,
        reason: reason,
        inCatalog: inCatalog || id > 0,
        availableCopies: totalCopies > 0 ? availableCopies : null,
        totalCopies: totalCopies > 0 ? totalCopies : null,
        learningOrder: learningOrder,
      );

  factory MatchedCatalogBook.fromJson(Map<String, dynamic> json) {
    final parsedId = (json['id'] as num?)?.toInt() ?? 0;
    final rawRating = json['rating'];
    final rating = rawRating is num ? rawRating.toDouble() : null;
    final rawDesc = json['description']?.toString().trim();
    final rawCover = json['cover_url']?.toString().trim();

    return MatchedCatalogBook(
      id: parsedId,
      googleBookId: json['google_book_id']?.toString(),
      title: (json['title'] ?? '').toString(),
      authors: (json['authors'] ?? json['author'] ?? 'Unknown author').toString(),
      category: (json['category'] ?? json['genre'] ?? 'General').toString(),
      description: (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc,
      isbn: json['isbn']?.toString(),
      coverUrl: (rawCover == null || rawCover.isEmpty) ? null : rawCover,
      difficultyLevel: json['difficulty_level']?.toString(),
      rating: (rating != null && rating > 0) ? rating : null,
      ratingsCount: json['ratings_count'] is num
          ? (json['ratings_count'] as num).toInt()
          : null,
      reason: (json['reason'] ?? '').toString(),
      inCatalog: json['in_catalog'] == true || parsedId > 0,
      availableCopies: (json['available_copies'] as num?)?.toInt() ?? 0,
      totalCopies: (json['total_copies'] as num?)?.toInt() ?? 0,
      learningOrder: json['learning_order'] is num
          ? (json['learning_order'] as num).toInt()
          : null,
    );
  }
}

class ChatReply {
  const ChatReply({
    required this.reply,
    this.mode,
    this.provider,
    this.suggestions = const [],
    this.matchedBooks = const [],
  });

  final String reply;
  final String? mode;
  final String? provider;
  final List<String> suggestions;
  final List<MatchedCatalogBook> matchedBooks;

  factory ChatReply.fromJson(Map<String, dynamic> json) {
    final rawSuggestions = json['suggestions'];
    final suggestions = rawSuggestions is List
        ? rawSuggestions
            .map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList()
        : <String>[];

    final rawBooks = json['matched_books'];
    final matchedBooks = rawBooks is List
        ? rawBooks
            .whereType<Map<String, dynamic>>()
            .map(MatchedCatalogBook.fromJson)
            .where((b) => b.title.trim().isNotEmpty)
            .toList()
        : <MatchedCatalogBook>[];

    return ChatReply(
      reply: (json['reply'] ?? '').toString(),
      mode: json['mode']?.toString(),
      provider: json['provider']?.toString(),
      suggestions: suggestions,
      matchedBooks: matchedBooks,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isError = false,
    this.suggestions = const [],
    this.matchedBooks = const [],
  });

  /// Matches Laravel validation: `in:user,assistant`.
  final String role;
  final String content;
  final DateTime timestamp;
  final bool isError;
  final List<String> suggestions;
  final List<MatchedCatalogBook> matchedBooks;

  bool get isUser => role == 'user';

  Map<String, String> toHistoryJson() => {
        'role': role,
        'content': content.length > 1000 ? content.substring(0, 1000) : content,
      };
}
