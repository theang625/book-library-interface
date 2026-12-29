import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/models/google_book_volume.dart';
import '../domain/models/ai_models.dart';

final aiAssistantRepositoryProvider = Provider<AiAssistantRepository>((ref) {
  return AiAssistantRepository(
    ref.watch(dioClientProvider),
    catalogRepository: ref.watch(catalogRepositoryProvider),
  );
});

class _CachedRecommendations {
  const _CachedRecommendations(this.value, this.cachedAt);

  final RecommendationsResponse value;
  final DateTime cachedAt;

  bool get isFresh =>
      DateTime.now().difference(cachedAt) < const Duration(minutes: 10);
}

class AiAssistantRepository {
  AiAssistantRepository(this._dio, {this.catalogRepository});

  final Dio _dio;
  final CatalogRepository? catalogRepository;

  static const Duration _aiReceiveTimeout = Duration(seconds: 30);
  static const Duration _enrichTimeout = Duration(seconds: 8);

  final Map<String, _CachedRecommendations> _recsCache = {};
  final Map<String, Future<RecommendationsResponse>> _inFlightRecs = {};
  final Map<String, GoogleBookVolume?> _volumeCache = {};

  void clearCache() {
    _recsCache.clear();
    _inFlightRecs.clear();
    _volumeCache.clear();
  }

  Future<RecommendationsResponse> getRecommendations({
    String? preferences,
    String? difficulty,
    String? learningGoal,
    List<String> favoriteGenres = const [],
    List<String> preferredAuthors = const [],
    List<String> readingHistory = const [],
    List<String> excludeTitles = const [],
    Map<String, List<String>> feedback = const {},
    int limit = 6,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    final normalizedPref = (preferences ?? '').trim();
    final cacheKey = [
      normalizedPref.toLowerCase(),
      (difficulty ?? '').toLowerCase(),
      favoriteGenres.join(',').toLowerCase(),
      preferredAuthors.join(',').toLowerCase(),
      excludeTitles.join(',').toLowerCase(),
      (feedback['disliked'] ?? const []).join(',').toLowerCase(),
      (feedback['not_interested'] ?? const []).join(',').toLowerCase(),
      (feedback['already_read'] ?? const []).join(',').toLowerCase(),
      '$limit:$offset',
    ].join('|');

    if (!forceRefresh) {
      final cached = _recsCache[cacheKey];
      if (cached != null && cached.isFresh) {
        return cached.value.copyWith(isFromCache: true);
      }
      final existing = _inFlightRecs[cacheKey];
      if (existing != null) {
        return existing;
      }
    }

    final future = _fetchRecommendations(
      preferences: normalizedPref,
      difficulty: difficulty,
      learningGoal: learningGoal,
      favoriteGenres: favoriteGenres,
      preferredAuthors: preferredAuthors,
      readingHistory: readingHistory,
      excludeTitles: excludeTitles,
      feedback: feedback,
      limit: limit,
      offset: offset,
    );

    _inFlightRecs[cacheKey] = future;
    try {
      final result = await future;
      _recsCache[cacheKey] = _CachedRecommendations(result, DateTime.now());
      return result;
    } finally {
      _inFlightRecs.remove(cacheKey);
    }
  }

  Future<RecommendationsResponse> _fetchRecommendations({
    required String preferences,
    String? difficulty,
    String? learningGoal,
    required List<String> favoriteGenres,
    required List<String> preferredAuthors,
    required List<String> readingHistory,
    required List<String> excludeTitles,
    required Map<String, List<String>> feedback,
    required int limit,
    required int offset,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (preferences.isNotEmpty) 'preferences': preferences,
        if (difficulty != null && difficulty.trim().isNotEmpty)
          'difficulty': difficulty.trim().toLowerCase(),
        if (learningGoal != null && learningGoal.trim().isNotEmpty)
          'learning_goal': learningGoal.trim(),
        if (favoriteGenres.isNotEmpty) 'favorite_genres': favoriteGenres,
        if (preferredAuthors.isNotEmpty) 'preferred_authors': preferredAuthors,
        if (readingHistory.isNotEmpty) 'reading_history': readingHistory,
        if (excludeTitles.isNotEmpty) 'exclude_titles': excludeTitles,
        if (feedback.values.any((l) => l.isNotEmpty)) 'feedback': feedback,
        'limit': limit,
        'offset': offset,
      };

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.aiRecommendations,
        data: payload,
        options: Options(receiveTimeout: _aiReceiveTimeout),
      );

      final parsed = RecommendationsResponse.fromJson(response.data ?? const {});
      final deduped = _deduplicate(parsed.recommendations);
      final enriched = await _enrichRecommendations(deduped);

      return parsed.copyWith(recommendations: enriched);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ChatReply> sendChatTurn({
    required String message,
    required List<ChatMessage> history,
    String? difficulty,
    List<String> favoriteGenres = const [],
    List<String> preferredAuthors = const [],
    List<String> readingHistory = const [],
    Map<String, List<String>> feedback = const {},
  }) async {
    try {
      final serializedHistory = history
          .where(
            (m) => !m.isError && (m.role == 'user' || m.role == 'assistant'),
          )
          .toList()
          .reversed
          .take(14)
          .toList()
          .reversed
          .map((m) => m.toHistoryJson())
          .toList();

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.aiChat,
        data: {
          'message': message.trim(),
          if (serializedHistory.isNotEmpty) 'history': serializedHistory,
          if (difficulty != null && difficulty.trim().isNotEmpty)
            'difficulty': difficulty.trim().toLowerCase(),
          if (favoriteGenres.isNotEmpty) 'favorite_genres': favoriteGenres,
          if (preferredAuthors.isNotEmpty)
            'preferred_authors': preferredAuthors,
          if (readingHistory.isNotEmpty) 'reading_history': readingHistory,
          if (feedback.values.any((l) => l.isNotEmpty)) 'feedback': feedback,
        },
        options: Options(receiveTimeout: _aiReceiveTimeout),
      );

      return ChatReply.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> sendChatMessage({
    required String message,
    required List<ChatMessage> history,
  }) async {
    final turn = await sendChatTurn(message: message, history: history);
    return turn.reply;
  }

  List<BookRecommendation> _deduplicate(List<BookRecommendation> items) {
    final seen = <String>{};
    final output = <BookRecommendation>[];
    for (final item in items) {
      final normTitle = item.title
          .split(':')
          .first
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
          .trim();
      final key = normTitle.isNotEmpty ? normTitle : item.uniqueKey;
      if (seen.add(key)) {
        output.add(item);
      }
    }
    return output;
  }

  /// Enriches sparse recommendation items (e.g. from an older backend) with real
  /// cover art, descriptions, ISBNs, and Google Books IDs using the existing book API.
  Future<List<BookRecommendation>> _enrichRecommendations(
    List<BookRecommendation> items,
  ) async {
    final catalogRepo = catalogRepository;
    if (catalogRepo == null || items.isEmpty) return items;

    final tasks = items.map((rec) async {
      final needsCover = rec.coverUrl == null || rec.coverUrl!.isEmpty;
      final needsDesc = rec.description == null || rec.description!.isEmpty;
      final needsIsbn = rec.isbn == null || rec.isbn!.isEmpty;
      if (!needsCover && !needsDesc && !needsIsbn) return rec;

      final lookupKey = rec.title.trim().toLowerCase();
      GoogleBookVolume? match;
      if (_volumeCache.containsKey(lookupKey)) {
        match = _volumeCache[lookupKey];
      } else {
        try {
          final res = await catalogRepo
              .searchGoogleBooks(query: rec.title, maxResults: 3)
              .timeout(_enrichTimeout);
          if (res.items.isNotEmpty) {
            final lowerTitle = lookupKey.split(':').first.trim();
            match = res.items.firstWhere(
              (v) => v.title.toLowerCase().contains(lowerTitle),
              orElse: () => res.items.first,
            );
          }
          _volumeCache[lookupKey] = match;
        } catch (_) {
          _volumeCache[lookupKey] = null;
          return rec;
        }
      }

      if (match == null) return rec;
      return rec.copyWith(
        coverUrl: needsCover ? match.thumbnail : rec.coverUrl,
        description: needsDesc ? match.description : rec.description,
        isbn: needsIsbn ? match.isbn : rec.isbn,
        googleBookId: rec.googleBookId ?? match.googleBookId,
      );
    });

    return Future.wait(tasks);
  }
}
