class BookRecommendation {
  const BookRecommendation({
    required this.title,
    required this.author,
    required this.genre,
    required this.reason,
  });

  final String title;
  final String author;
  final String genre;
  final String reason;

  factory BookRecommendation.fromJson(Map<String, dynamic> json) {
    return BookRecommendation(
      title: (json['title'] ?? '').toString(),
      author: (json['author'] ?? 'Unknown author').toString(),
      genre: (json['genre'] ?? 'General').toString(),
      reason: (json['reason'] ?? '').toString(),
    );
  }
}

class RecommendationsResponse {
  const RecommendationsResponse({
    required this.basedOnHistory,
    required this.recommendations,
    this.userId,
  });

  final int? userId;
  final bool basedOnHistory;
  final List<BookRecommendation> recommendations;

  factory RecommendationsResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['recommendations'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(BookRecommendation.fromJson)
            .toList()
        : <BookRecommendation>[];

    return RecommendationsResponse(
      userId:
          json['user_id'] is num ? (json['user_id'] as num).toInt() : null,
      basedOnHistory: json['based_on_history'] == true,
      recommendations: items,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isError = false,
  });

  /// Matches Laravel validation: `in:user,assistant`.
  final String role;
  final String content;
  final DateTime timestamp;
  final bool isError;

  bool get isUser => role == 'user';

  Map<String, String> toHistoryJson() => {
        'role': role,
        'content': content.length > 1000 ? content.substring(0, 1000) : content,
      };
}
