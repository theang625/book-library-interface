import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/ai_assistant_repository.dart';
import '../../domain/models/ai_models.dart';

// -----------------------------------------------------------------------------
// Personalized Recommendations
// -----------------------------------------------------------------------------

final recommendationsProvider =
    AsyncNotifierProvider<RecommendationsNotifier, RecommendationsResponse>(
  RecommendationsNotifier.new,
);

class RecommendationsNotifier extends AsyncNotifier<RecommendationsResponse> {
  String _lastPreferences = '';

  String get lastPreferences => _lastPreferences;

  @override
  Future<RecommendationsResponse> build() async {
    return ref.watch(aiAssistantRepositoryProvider).getRecommendations();
  }

  Future<void> fetch({String? preferences}) async {
    _lastPreferences = (preferences ?? '').trim();
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(aiAssistantRepositoryProvider).getRecommendations(
            preferences: _lastPreferences.isEmpty ? null : _lastPreferences,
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
  });

  final List<ChatMessage> messages;
  final bool isSending;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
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
              'Hi! I\'m your AI Library Assistant. Ask me for book recommendations, topic guides, or help finding what to read next.',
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
      final reply =
          await ref.read(aiAssistantRepositoryProvider).sendChatMessage(
                message: text,
                history: previousHistory,
              );
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            role: 'assistant',
            content: reply.isEmpty
                ? 'I did not receive a response. Please try asking again.'
                : reply,
            timestamp: DateTime.now(),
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
