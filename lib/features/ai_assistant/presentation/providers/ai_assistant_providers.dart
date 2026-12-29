import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/library_preferences_storage.dart';
import '../../data/ai_assistant_repository.dart';
import '../../domain/models/ai_models.dart';

// -----------------------------------------------------------------------------
// Personalized Recommendations (debounced, cached, paginated, feedback-aware)
// -----------------------------------------------------------------------------

class RecommendationsState {
  const RecommendationsState({
    this.response = const RecommendationsResponse(
      basedOnHistory: false,
      recommendations: [],
    ),
    this.isLoadingMore = false,
    this.loadMoreError,
    this.query = '',
  });

  final RecommendationsResponse response;
  final bool isLoadingMore;
  final String? loadMoreError;
  final String query;

  bool get hasMore => response.hasMore;

  RecommendationsState copyWith({
    RecommendationsResponse? response,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    String? query,
  }) {
    return RecommendationsState(
      response: response ?? this.response,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      query: query ?? this.query,
    );
  }
}

final recommendationsProvider =
    AsyncNotifierProvider<RecommendationsNotifier, RecommendationsState>(
  RecommendationsNotifier.new,
);

class RecommendationsNotifier extends AsyncNotifier<RecommendationsState> {
  static const int _pageSize = 6;

  String _lastPreferences = '';
  Timer? _debounce;
  int _generation = 0;

  String get lastPreferences => _lastPreferences;

  @override
  Future<RecommendationsState> build() async {
    ref.onDispose(() => _debounce?.cancel());
    final res = await _fetchPage(
      preferences: _lastPreferences,
      offset: 0,
      forceRefresh: false,
    );
    return RecommendationsState(response: res, query: _lastPreferences);
  }

  Future<RecommendationsResponse> _fetchPage({
    required String preferences,
    required int offset,
    List<String> excludeTitles = const [],
    bool forceRefresh = false,
  }) async {
    final prefs = ref.read(libraryPreferencesProvider);
    final profile = prefs.recommendationProfile;
    final readingHistoryTitles =
        prefs.readingHistory.map((e) => e.title).take(12).toList();

    return ref.read(aiAssistantRepositoryProvider).getRecommendations(
          preferences: preferences.isEmpty ? null : preferences,
          difficulty: profile.difficultyLevel,
          learningGoal:
              profile.learningGoal.isEmpty ? null : profile.learningGoal,
          favoriteGenres: profile.preferredGenres,
          preferredAuthors: profile.preferredAuthors,
          readingHistory: readingHistoryTitles,
          excludeTitles: excludeTitles,
          feedback: prefs.feedbackPayload,
          limit: _pageSize,
          offset: offset,
          forceRefresh: forceRefresh,
        );
  }

  void searchDebounced(String rawQuery) {
    _debounce?.cancel();
    final trimmed = rawQuery.trim();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (_lastPreferences == trimmed && state.hasValue) return;
      fetch(preferences: trimmed);
    });
  }

  Future<void> fetch({String? preferences, bool forceRefresh = false}) async {
    _debounce?.cancel();
    _lastPreferences = (preferences ?? '').trim();
    final gen = ++_generation;
    state = const AsyncLoading();

    try {
      final res = await _fetchPage(
        preferences: _lastPreferences,
        offset: 0,
        forceRefresh: forceRefresh,
      );
      if (gen != _generation) return;
      state = AsyncData(
        RecommendationsState(response: res, query: _lastPreferences),
      );
    } catch (e, st) {
      if (gen != _generation) return;
      state = AsyncError(e, st);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    final gen = _generation;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    try {
      final existingTitles =
          current.response.recommendations.map((r) => r.title).toList();
      final nextPage = await _fetchPage(
        preferences: _lastPreferences,
        offset: current.response.recommendations.length,
        excludeTitles: existingTitles,
      );
      if (gen != _generation) return;

      final existingKeys =
          current.response.recommendations.map((r) => r.uniqueKey).toSet();
      final newItems = nextPage.recommendations
          .where((r) => !existingKeys.contains(r.uniqueKey))
          .toList();

      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          response: current.response.copyWith(
            recommendations: [
              ...current.response.recommendations,
              ...newItems,
            ],
            offset: current.response.recommendations.length,
            hasMore: nextPage.hasMore && newItems.isNotEmpty,
            total: nextPage.total,
            isFromCache: false,
          ),
        ),
      );
    } catch (e) {
      if (gen != _generation) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: e.toString()),
      );
    }
  }

  void removeRecommendationLocally(String bookKey) {
    final current = state.value;
    if (current == null) return;
    final filtered = current.response.recommendations
        .where((r) => r.uniqueKey != bookKey)
        .toList();
    state = AsyncData(
      current.copyWith(
        response: current.response.copyWith(recommendations: filtered),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Conversational AI Chat
// -----------------------------------------------------------------------------

class AiChatState {
  const AiChatState({
    this.messages = const [],
    this.isSending = false,
    this.mode,
  });

  final List<ChatMessage> messages;
  final bool isSending;
  final String? mode;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
    String? mode,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      mode: mode ?? this.mode,
    );
  }
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);

class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() {
    return AiChatState(
      messages: [
        ChatMessage(
          role: 'assistant',
          content:
              '### Welcome to your AI Library Assistant\n\nI can recommend **real, verified books** tailored to your level, check live availability, track your loans & due dates, and answer follow-up questions.\n\n> Try: *"I want to learn Flutter from zero"* or *"I like business and psychology"*.',
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isSending) return;

    final previousHistory = List<ChatMessage>.from(state.messages);
    final userMessage = ChatMessage(
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...previousHistory, userMessage],
      isSending: true,
    );

    try {
      final prefs = ref.read(libraryPreferencesProvider);
      final profile = prefs.recommendationProfile;
      final readingHistoryTitles =
          prefs.readingHistory.map((e) => e.title).take(12).toList();

      final result =
          await ref.read(aiAssistantRepositoryProvider).sendChatTurn(
                message: text,
                history: previousHistory,
                difficulty: profile.difficultyLevel,
                favoriteGenres: profile.preferredGenres,
                preferredAuthors: profile.preferredAuthors,
                readingHistory: readingHistoryTitles,
                feedback: prefs.feedbackPayload,
              );

      state = state.copyWith(
        mode: result.mode ?? state.mode,
        messages: [
          ...state.messages,
          ChatMessage(
            role: 'assistant',
            content: result.reply.isEmpty
                ? 'I did not receive a response. Please try asking again.'
                : result.reply,
            timestamp: DateTime.now(),
            suggestions: result.suggestions,
            matchedBooks: result.matchedBooks,
          ),
        ],
        isSending: false,
      );
    } catch (e) {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            role: 'assistant',
            content: e.toString(),
            timestamp: DateTime.now(),
            isError: true,
          ),
        ],
        isSending: false,
      );
    }
  }

  void clear() {
    state = build();
  }
}
