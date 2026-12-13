import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/constants/api_constants.dart';
import '../domain/models/ai_models.dart';

final aiAssistantRepositoryProvider = Provider<AiAssistantRepository>((ref) {
  return AiAssistantRepository(ref.watch(dioClientProvider));
});

class AiAssistantRepository {
  AiAssistantRepository(this._dio);

  final Dio _dio;

  Future<RecommendationsResponse> getRecommendations({
    String? preferences,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.aiRecommendations,
        data: {
          if (preferences != null && preferences.trim().isNotEmpty)
            'preferences': preferences.trim(),
        },
      );
      return RecommendationsResponse.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> sendChatMessage({
    required String message,
    required List<ChatMessage> history,
  }) async {
    try {
      final serializedHistory = history
          .where((m) => !m.isError && (m.role == 'user' || m.role == 'assistant'))
          .toList()
          .reversed
          .take(12)
          .toList()
          .reversed
          .map((m) => m.toHistoryJson())
          .toList();

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.aiChat,
        data: {
          'message': message.trim(),
          if (serializedHistory.isNotEmpty) 'history': serializedHistory,
        },
      );
      return (response.data?['reply'] ?? '').toString();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
