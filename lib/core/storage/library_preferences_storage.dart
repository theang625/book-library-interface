import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/catalog/domain/models/book.dart';

class ReadingProgressEntry {
  const ReadingProgressEntry({
    required this.bookKey,
    this.bookId,
    required this.title,
    required this.authors,
    this.isbn,
    this.googleBookId,
    this.categoryName,
    this.coverUrl,
    this.pdfUrl,
    this.description,
    required this.currentPage,
    required this.totalPages,
    required this.sourceType,
    required this.updatedAt,
  });

  final String bookKey;
  final int? bookId;
  final String title;
  final String authors;
  final String? isbn;
  final String? googleBookId;
  final String? categoryName;
  final String? coverUrl;
  final String? pdfUrl;
  final String? description;
  final int currentPage;
  final int totalPages;
  final String sourceType;
  final DateTime updatedAt;

  double get progressFraction {
    if (totalPages <= 1) return currentPage > 0 ? 1.0 : 0.15;
    return ((currentPage + 1) / totalPages).clamp(0.02, 1.0);
  }

  int get progressPercent => (progressFraction * 100).round().clamp(1, 100);

  Map<String, dynamic> toJson() => {
        'book_key': bookKey,
        'book_id': bookId,
        'title': title,
        'authors': authors,
        'isbn': isbn,
        'google_book_id': googleBookId,
        'category_name': categoryName,
        'cover_url': coverUrl,
        'pdf_url': pdfUrl,
        'description': description,
        'current_page': currentPage,
        'total_pages': totalPages,
        'source_type': sourceType,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory ReadingProgressEntry.fromJson(Map<String, dynamic> json) {
    return ReadingProgressEntry(
      bookKey: (json['book_key'] ?? '').toString(),
      bookId: (json['book_id'] as num?)?.toInt(),
      title: (json['title'] ?? 'Untitled').toString(),
      authors: (json['authors'] ?? 'Unknown Author').toString(),
      isbn: json['isbn']?.toString(),
      googleBookId: json['google_book_id']?.toString(),
      categoryName: json['category_name']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      pdfUrl: json['pdf_url']?.toString(),
      description: json['description']?.toString(),
      currentPage: (json['current_page'] as num?)?.toInt() ?? 0,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
      sourceType: (json['source_type'] ?? 'fullText').toString(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ReaderBookmarkEntry {
  const ReaderBookmarkEntry({
    required this.id,
    required this.bookKey,
    required this.bookTitle,
    required this.pageIndex,
    required this.label,
    required this.excerpt,
    required this.sourceType,
    required this.createdAt,
  });

  final String id;
  final String bookKey;
  final String bookTitle;
  final int pageIndex;
  final String label;
  final String excerpt;
  final String sourceType;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_key': bookKey,
        'book_title': bookTitle,
        'page_index': pageIndex,
        'label': label,
        'excerpt': excerpt,
        'source_type': sourceType,
        'created_at': createdAt.toIso8601String(),
      };

  factory ReaderBookmarkEntry.fromJson(Map<String, dynamic> json) {
    return ReaderBookmarkEntry(
      id: (json['id'] ?? '').toString(),
      bookKey: (json['book_key'] ?? '').toString(),
      bookTitle: (json['book_title'] ?? '').toString(),
      pageIndex: (json['page_index'] as num?)?.toInt() ?? 0,
      label: (json['label'] ?? 'Bookmark').toString(),
      excerpt: (json['excerpt'] ?? '').toString(),
      sourceType: (json['source_type'] ?? 'fullText').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class SavedBookEntry {
  const SavedBookEntry({
    required this.bookKey,
    this.bookId,
    required this.title,
    required this.authors,
    this.isbn,
    this.googleBookId,
    this.categoryName,
    this.coverUrl,
    this.description,
    required this.savedAt,
  });

  final String bookKey;
  final int? bookId;
  final String title;
  final String authors;
  final String? isbn;
  final String? googleBookId;
  final String? categoryName;
  final String? coverUrl;
  final String? description;
  final DateTime savedAt;

  factory SavedBookEntry.fromBook(Book book) {
    return SavedBookEntry(
      bookKey: book.uniqueKey,
      bookId: book.id > 0 ? book.id : null,
      title: book.title,
      authors: book.authors,
      isbn: book.isbn,
      googleBookId: book.googleBookId,
      categoryName: book.category?.name,
      coverUrl: book.coverUrl,
      description: book.description,
      savedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'book_key': bookKey,
        'book_id': bookId,
        'title': title,
        'authors': authors,
        'isbn': isbn,
        'google_book_id': googleBookId,
        'category_name': categoryName,
        'cover_url': coverUrl,
        'description': description,
        'saved_at': savedAt.toIso8601String(),
      };

  factory SavedBookEntry.fromJson(Map<String, dynamic> json) {
    return SavedBookEntry(
      bookKey: (json['book_key'] ?? '').toString(),
      bookId: (json['book_id'] as num?)?.toInt(),
      title: (json['title'] ?? 'Untitled').toString(),
      authors: (json['authors'] ?? 'Unknown Author').toString(),
      isbn: json['isbn']?.toString(),
      googleBookId: json['google_book_id']?.toString(),
      categoryName: json['category_name']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      description: json['description']?.toString(),
      savedAt: DateTime.tryParse((json['saved_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class RecommendationProfile {
  const RecommendationProfile({
    this.preferredGenres = const [],
    this.difficultyLevel,
    this.learningGoal = '',
    this.preferredAuthors = const [],
  });

  final List<String> preferredGenres;
  final String? difficultyLevel;
  final String learningGoal;
  final List<String> preferredAuthors;

  bool get hasAnyPreference =>
      preferredGenres.isNotEmpty ||
      (difficultyLevel != null && difficultyLevel!.isNotEmpty) ||
      learningGoal.trim().isNotEmpty ||
      preferredAuthors.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'preferred_genres': preferredGenres,
        'difficulty_level': difficultyLevel,
        'learning_goal': learningGoal,
        'preferred_authors': preferredAuthors,
      };

  factory RecommendationProfile.fromJson(Map<String, dynamic> json) {
    List<String> parseStrings(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    }

    final diff = json['difficulty_level']?.toString().trim();
    return RecommendationProfile(
      preferredGenres: parseStrings(json['preferred_genres']),
      difficultyLevel: (diff == null || diff.isEmpty) ? null : diff,
      learningGoal: (json['learning_goal'] ?? '').toString(),
      preferredAuthors: parseStrings(json['preferred_authors']),
    );
  }
}

class RecommendationFeedbackEntry {
  const RecommendationFeedbackEntry({
    required this.key,
    required this.title,
    required this.type,
    required this.updatedAt,
  });

  final String key;
  final String title;
  /// One of: `liked`, `disliked`, `not_interested`, `already_read`.
  final String type;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'key': key,
        'title': title,
        'type': type,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory RecommendationFeedbackEntry.fromJson(Map<String, dynamic> json) {
    return RecommendationFeedbackEntry(
      key: (json['key'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class LibraryPreferencesState {
  const LibraryPreferencesState({
    this.readingHistory = const [],
    this.bookmarks = const [],
    this.favorites = const [],
    this.readingList = const [],
    this.recommendationFeedback = const {},
    this.recommendationProfile = const RecommendationProfile(),
    this.readerFontSize = 17.0,
    this.readerTheme = 'sepia',
  });

  final List<ReadingProgressEntry> readingHistory;
  final List<ReaderBookmarkEntry> bookmarks;
  final List<SavedBookEntry> favorites;
  final List<SavedBookEntry> readingList;
  final Map<String, RecommendationFeedbackEntry> recommendationFeedback;
  final RecommendationProfile recommendationProfile;
  final double readerFontSize;
  final String readerTheme;

  ReadingProgressEntry? progressFor(String bookKey) {
    for (final entry in readingHistory) {
      if (entry.bookKey == bookKey) return entry;
    }
    return null;
  }

  List<ReaderBookmarkEntry> bookmarksFor(String bookKey) =>
      bookmarks.where((b) => b.bookKey == bookKey).toList();

  bool isFavorite(String bookKey) =>
      favorites.any((f) => f.bookKey == bookKey);

  bool isInReadingList(String bookKey) =>
      readingList.any((r) => r.bookKey == bookKey);

  String? feedbackTypeFor(String bookKey) =>
      recommendationFeedback[bookKey]?.type;

  Map<String, List<String>> get feedbackPayload => {
        'liked': recommendationFeedback.values
            .where((e) => e.type == 'liked')
            .map((e) => e.title)
            .toList(),
        'disliked': recommendationFeedback.values
            .where((e) => e.type == 'disliked')
            .map((e) => e.title)
            .toList(),
        'not_interested': recommendationFeedback.values
            .where((e) => e.type == 'not_interested')
            .map((e) => e.title)
            .toList(),
        'already_read': recommendationFeedback.values
            .where((e) => e.type == 'already_read')
            .map((e) => e.title)
            .toList(),
      };

  LibraryPreferencesState copyWith({
    List<ReadingProgressEntry>? readingHistory,
    List<ReaderBookmarkEntry>? bookmarks,
    List<SavedBookEntry>? favorites,
    List<SavedBookEntry>? readingList,
    Map<String, RecommendationFeedbackEntry>? recommendationFeedback,
    RecommendationProfile? recommendationProfile,
    double? readerFontSize,
    String? readerTheme,
  }) {
    return LibraryPreferencesState(
      readingHistory: readingHistory ?? this.readingHistory,
      bookmarks: bookmarks ?? this.bookmarks,
      favorites: favorites ?? this.favorites,
      readingList: readingList ?? this.readingList,
      recommendationFeedback:
          recommendationFeedback ?? this.recommendationFeedback,
      recommendationProfile:
          recommendationProfile ?? this.recommendationProfile,
      readerFontSize: readerFontSize ?? this.readerFontSize,
      readerTheme: readerTheme ?? this.readerTheme,
    );
  }
}

final libraryPreferencesProvider =
    NotifierProvider<LibraryPreferencesNotifier, LibraryPreferencesState>(
  LibraryPreferencesNotifier.new,
);

class LibraryPreferencesNotifier extends Notifier<LibraryPreferencesState> {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _prefsKey = 'libraryhub_reader_prefs_v1';
  static const String _offlineBooksKey = 'libraryhub_offline_books_v1';

  @override
  LibraryPreferencesState build() {
    _hydrate();
    return const LibraryPreferencesState();
  }

  Future<void> _hydrate() async {
    try {
      final raw = await _storage.read(key: _prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final history = (decoded['reading_history'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReadingProgressEntry.fromJson)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      final bookmarks = (decoded['bookmarks'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReaderBookmarkEntry.fromJson)
          .toList();

      final favorites = (decoded['favorites'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SavedBookEntry.fromJson)
          .toList();

      final readingList =
          (decoded['reading_list'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(SavedBookEntry.fromJson)
              .toList();

      final rawFeedback = decoded['recommendation_feedback'];
      final feedback = <String, RecommendationFeedbackEntry>{};
      if (rawFeedback is Map<String, dynamic>) {
        rawFeedback.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            feedback[k] = RecommendationFeedbackEntry.fromJson(v);
          }
        });
      }

      final rawProfile = decoded['recommendation_profile'];
      final profile = rawProfile is Map<String, dynamic>
          ? RecommendationProfile.fromJson(rawProfile)
          : const RecommendationProfile();

      state = LibraryPreferencesState(
        readingHistory: history,
        bookmarks: bookmarks,
        favorites: favorites,
        readingList: readingList,
        recommendationFeedback: feedback,
        recommendationProfile: profile,
        readerFontSize:
            (decoded['reader_font_size'] as num?)?.toDouble() ?? 17.0,
        readerTheme: (decoded['reader_theme'] ?? 'sepia').toString(),
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final payload = jsonEncode({
        'reading_history': state.readingHistory.map((e) => e.toJson()).toList(),
        'bookmarks': state.bookmarks.map((e) => e.toJson()).toList(),
        'favorites': state.favorites.map((e) => e.toJson()).toList(),
        'reading_list': state.readingList.map((e) => e.toJson()).toList(),
        'recommendation_feedback': state.recommendationFeedback
            .map((k, v) => MapEntry(k, v.toJson())),
        'recommendation_profile': state.recommendationProfile.toJson(),
        'reader_font_size': state.readerFontSize,
        'reader_theme': state.readerTheme,
      });
      await _storage.write(key: _prefsKey, value: payload);
    } catch (_) {}
  }

  void saveReadingProgress(ReadingProgressEntry entry) {
    final updated = [
      entry,
      for (final item in state.readingHistory)
        if (item.bookKey != entry.bookKey) item,
    ].take(25).toList();
    state = state.copyWith(readingHistory: updated);
    _persist();
  }

  void toggleFavoriteBook(Book book) {
    toggleFavoriteEntry(SavedBookEntry.fromBook(book));
  }

  void toggleFavoriteEntry(SavedBookEntry entry) {
    final exists = state.isFavorite(entry.bookKey);
    final updated = exists
        ? state.favorites.where((f) => f.bookKey != entry.bookKey).toList()
        : [entry, ...state.favorites];
    state = state.copyWith(favorites: updated);
    _persist();
  }

  void toggleReadingListBook(Book book) {
    toggleReadingListEntry(SavedBookEntry.fromBook(book));
  }

  void toggleReadingListEntry(SavedBookEntry entry) {
    final exists = state.isInReadingList(entry.bookKey);
    final updated = exists
        ? state.readingList.where((r) => r.bookKey != entry.bookKey).toList()
        : [entry, ...state.readingList];
    state = state.copyWith(readingList: updated);
    _persist();
  }

  void setRecommendationFeedback({
    required String bookKey,
    required String title,
    required String? type,
  }) {
    final updated =
        Map<String, RecommendationFeedbackEntry>.from(state.recommendationFeedback);
    if (type == null || type.isEmpty || updated[bookKey]?.type == type) {
      updated.remove(bookKey);
    } else {
      updated[bookKey] = RecommendationFeedbackEntry(
        key: bookKey,
        title: title,
        type: type,
        updatedAt: DateTime.now(),
      );
    }
    state = state.copyWith(recommendationFeedback: updated);
    _persist();
  }

  void updateRecommendationProfile(RecommendationProfile profile) {
    state = state.copyWith(recommendationProfile: profile);
    _persist();
  }

  void addBookmark({
    required String bookKey,
    required String bookTitle,
    required int pageIndex,
    required String label,
    required String excerpt,
    required String sourceType,
  }) {
    final existingIdx = state.bookmarks.indexWhere(
      (b) =>
          b.bookKey == bookKey &&
          b.pageIndex == pageIndex &&
          b.sourceType == sourceType,
    );
    if (existingIdx >= 0) return;

    final bookmark = ReaderBookmarkEntry(
      id: '${bookKey}_${sourceType}_${pageIndex}_${DateTime.now().millisecondsSinceEpoch}',
      bookKey: bookKey,
      bookTitle: bookTitle,
      pageIndex: pageIndex,
      label: label,
      excerpt: excerpt,
      sourceType: sourceType,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(bookmarks: [bookmark, ...state.bookmarks]);
    _persist();
  }

  void removeBookmark(String bookmarkId) {
    state = state.copyWith(
      bookmarks: state.bookmarks.where((b) => b.id != bookmarkId).toList(),
    );
    _persist();
  }

  void setReaderFontSize(double size) {
    final clamped = size.clamp(13.0, 26.0);
    if (state.readerFontSize == clamped) return;
    state = state.copyWith(readerFontSize: clamped);
    _persist();
  }

  void setReaderTheme(String themeName) {
    if (state.readerTheme == themeName) return;
    state = state.copyWith(readerTheme: themeName);
    _persist();
  }

  static Future<void> cacheCatalogBooks(List<Book> books) async {
    try {
      final jsonStr =
          jsonEncode(books.take(20).map((b) => b.toJson()).toList());
      await _storage.write(key: _offlineBooksKey, value: jsonStr);
    } catch (_) {}
  }

  static Future<List<Book>> readCachedCatalogBooks() async {
    try {
      final raw = await _storage.read(key: _offlineBooksKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(Book.fromJson)
            .toList();
      }
    } catch (_) {}
    return const [];
  }
}
