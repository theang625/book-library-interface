import 'package:book_library_interface/features/ai_assistant/data/ai_assistant_repository.dart';
import 'package:book_library_interface/features/ai_assistant/domain/models/ai_models.dart';
import 'package:book_library_interface/features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAiAssistantRepository implements AiAssistantRepository {
  @override
  Future<RecommendationsResponse> getRecommendations({
    String? preferences,
  }) async {
    return const RecommendationsResponse(
      userId: 1,
      basedOnHistory: true,
      recommendations: [
        BookRecommendation(
          title: 'Designing Data-Intensive Applications',
          author: 'Martin Kleppmann',
          genre: 'System Design',
          reason: 'Great fit for distributed systems.',
        ),
      ],
    );
  }

  @override
  Future<String> sendChatMessage({
    required String message,
    required List<ChatMessage> history,
  }) async {
    return 'Check out Clean Code by Robert C. Martin!';
  }
}

void main() {
  testWidgets('AiAssistantScreen sends chat and displays recommendations',
      (tester) async {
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
    expect(find.text('Check out Clean Code by Robert C. Martin!'),
        findsOneWidget);

    // Switch to For You recommendations tab
    await tester.tap(find.text('For You'));
    await tester.pumpAndSettle();

    expect(
      find.text('Designing Data-Intensive Applications'),
      findsOneWidget,
    );
    expect(find.text('Based on your borrowing history'), findsOneWidget);
  });
}
