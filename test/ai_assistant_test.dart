import 'package:book_library_interface/features/ai_assistant/data/ai_assistant_repository.dart';
import 'package:book_library_interface/features/ai_assistant/domain/models/ai_models.dart';
import 'package:book_library_interface/features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import 'package:book_library_interface/features/catalog/data/catalog_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAiAssistantRepository implements AiAssistantRepository {
  @override
  CatalogRepository? get catalogRepository => null;

  @override
  void clearCache() {}

  @override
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
    return const RecommendationsResponse(
      userId: 1,
      basedOnHistory: true,
      mode: 'smart_catalog',
      total: 1,
      hasMore: false,
      recommendations: [
        BookRecommendation(
          bookId: 42,
          title: 'Designing Data-Intensive Applications',
          author: 'Martin Kleppmann',
          genre: 'System Design',
          description: 'Reliable, scalable, and maintainable data systems.',
          difficultyLevel: 'Advanced',
          rating: 4.8,
          reason: 'Great fit for distributed systems.',
          inCatalog: true,
          availableCopies: 2,
          totalCopies: 3,
        ),
      ],
    );
  }

  @override
  Future<ChatReply> sendChatTurn({
    required String message,
    required List<ChatMessage> history,
    String? difficulty,
    List<String> favoriteGenres = const [],
    List<String> preferredAuthors = const [],
    List<String> readingHistory = const [],
    Map<String, List<String>> feedback = const {},
  }) async {
    return const ChatReply(
      reply:
          '### Top Pick\n\n1. **Clean Code** by *Robert C. Martin*\n\n| Book | Level |\n| --- | --- |\n| Clean Code | Intermediate |\n\n> Start with Clean Code first.',
      mode: 'smart_catalog',
      provider: 'local_catalog',
      suggestions: ['Which is best for beginners?'],
      matchedBooks: [
        MatchedCatalogBook(
          id: 1,
          title: 'Clean Code',
          authors: 'Robert C. Martin',
          category: 'Software Engineering',
          difficultyLevel: 'Intermediate',
          rating: 4.5,
          reason: 'Matches your software craftsmanship goal.',
          inCatalog: true,
          availableCopies: 1,
          totalCopies: 3,
        ),
      ],
    );
  }

  @override
  Future<String> sendChatMessage({
    required String message,
    required List<ChatMessage> history,
  }) async {
    final turn = await sendChatTurn(message: message, history: history);
    return turn.reply;
  }
}

void main() {
  testWidgets(
      'AiAssistantScreen renders formatted markdown, rich cards, actions, and recommendations',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiAssistantRepositoryProvider
              .overrideWithValue(_FakeAiAssistantRepository()),
        ],
        child: const MaterialApp(home: AiAssistantScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Send a chat message
    await tester.enterText(
      find.byType(TextField),
      'Any recommendations for clean code?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Any recommendations for clean code?'), findsOneWidget);
    expect(find.text('Smart Catalog'), findsOneWidget);
    // Rich Markdown heading + table header + book card
    expect(find.text('Top Pick'), findsOneWidget);
    expect(find.text('Clean Code'), findsWidgets);
    expect(find.text('Which is best for beginners?'), findsOneWidget);
    expect(find.text('1/3 avail'), findsOneWidget);
    expect(find.text('Reading List'), findsOneWidget);

    // Switch to For You recommendations tab
    await tester.tap(find.text('For You'));
    await tester.pumpAndSettle();

    expect(
      find.text('Designing Data-Intensive Applications'),
      findsOneWidget,
    );
    expect(find.text('Based on your borrowing history'), findsOneWidget);
    expect(find.text('2/3 avail'), findsOneWidget);
    expect(find.text('★ 4.8'), findsOneWidget);
    expect(find.text('Like'), findsOneWidget);
    expect(find.text('Not interested'), findsOneWidget);

    // Test Favorite & Reading List toggles work on the recommendation card
    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();
    expect(find.text('Favorited'), findsOneWidget);

    await tester.tap(find.text('Reading List'));
    await tester.pumpAndSettle();
    expect(find.text('In List'), findsOneWidget);
  });
}
