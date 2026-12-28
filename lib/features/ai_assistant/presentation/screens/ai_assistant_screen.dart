import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../domain/models/ai_models.dart';
import '../providers/ai_assistant_providers.dart';

class AiAssistantScreen extends ConsumerWidget {
  const AiAssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.aiAccent,
                size: 20,
              ),
              SizedBox(width: 8),
              Text('AI Assistant'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Clear chat',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => ref.read(aiChatProvider.notifier).clear(),
            ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.aiAccent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.aiAccent,
            tabs: [
              Tab(icon: Icon(Icons.chat_bubble_outline_rounded), text: 'Chat'),
              Tab(icon: Icon(Icons.recommend_outlined), text: 'For You'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ChatTab(),
            _RecommendationsTab(),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Chat Tab
// -----------------------------------------------------------------------------

class _ChatTab extends ConsumerStatefulWidget {
  const _ChatTab();

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  static const _quickPrompts = [
    'Best books for learning Python?',
    'Recommend a software architecture book',
    'Books for beginners in databases',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _send([String? preset]) {
    final text = preset ?? _inputController.text;
    if (text.trim().isEmpty) return;
    _inputController.clear();
    ref.read(aiChatProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(aiChatProvider);

    ref.listen(aiChatProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length) {
        _scrollToBottom();
      }
    });

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            itemCount: chatState.messages.length + (chatState.isSending ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= chatState.messages.length) {
                return const _TypingBubble();
              }
              return _MessageBubble(message: chatState.messages[index]);
            },
          ),
        ),

        if (chatState.messages.length <= 1)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final prompt = _quickPrompts[index];
                return ActionChip(
                  label: Text(
                    prompt,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.aiAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: AppColors.aiAccentSoft,
                  side: BorderSide(
                    color: AppColors.aiAccent.withValues(alpha: 0.2),
                  ),
                  onPressed: chatState.isSending ? null : () => _send(prompt),
                );
              },
            ),
          ),

        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    textInputAction: TextInputAction.send,
                    minLines: 1,
                    maxLines: 3,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Ask the AI librarian...',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: chatState.isSending ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.aiAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUser = message.isUser;
    final bgColor = message.isError
        ? (isDark ? const Color(0xFF451218) : AppColors.errorSoft)
        : (isUser
            ? AppColors.primary
            : (isDark ? AppColors.darkSurface : AppColors.surface));
    final fgColor = message.isError
        ? (isDark ? const Color(0xFFFCA5A5) : AppColors.error)
        : (isUser
            ? Colors.white
            : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary));

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser || message.isError
              ? null
              : Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
        ),
        child: Text(
          message.content,
          style: TextStyle(
            color: fgColor,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.aiAccentSoft.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.aiAccent,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Thinking...',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.aiAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Recommendations Tab
// -----------------------------------------------------------------------------

class _RecommendationsTab extends ConsumerStatefulWidget {
  const _RecommendationsTab();

  @override
  ConsumerState<_RecommendationsTab> createState() =>
      _RecommendationsTabState();
}

class _RecommendationsTabState extends ConsumerState<_RecommendationsTab> {
  final _prefsController = TextEditingController();

  static const _topicSuggestions = [
    'Distributed systems',
    'Clean code & architecture',
    'Machine learning',
    'UI/UX design',
  ];

  @override
  void dispose() {
    _prefsController.dispose();
    super.dispose();
  }

  void _refresh([String? topic]) {
    if (topic != null) {
      _prefsController.text = topic;
    }
    ref
        .read(recommendationsProvider.notifier)
        .fetch(preferences: _prefsController.text);
  }

  @override
  Widget build(BuildContext context) {
    final recsAsync = ref.watch(recommendationsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personalize Recommendations',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _prefsController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _refresh(),
                        decoration: const InputDecoration(
                          hintText: 'Topics, genres, or skills...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _refresh(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.aiAccent,
                        minimumSize: const Size(64, 48),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final topic in _topicSuggestions)
                      ActionChip(
                        label: Text(
                          topic,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => _refresh(topic),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        recsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.aiAccent),
            ),
          ),
          error: (e, _) => ErrorState(
            message: e.toString(),
            onRetry: _refresh,
          ),
          data: (data) {
            if (data.recommendations.isEmpty) {
              return const EmptyState(
                icon: Icons.auto_awesome_outlined,
                title: 'No recommendations yet',
                message: 'Enter a topic above to get personalized picks.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data.basedOnHistory) ...[
                  const StatusBadge(
                    label: 'Based on your borrowing history',
                    tone: BadgeTone.ai,
                    icon: Icons.history_rounded,
                  ),
                  const SizedBox(height: 12),
                ],
                for (final rec in data.recommendations) ...[
                  _RecommendationCard(rec: rec),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.rec});

  final BookRecommendation rec;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    rec.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(label: rec.genre, tone: BadgeTone.ai),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              rec.author,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (rec.reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                rec.reason,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
