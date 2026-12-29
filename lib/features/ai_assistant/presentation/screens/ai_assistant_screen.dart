import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/storage/library_preferences_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../domain/models/ai_models.dart';
import '../providers/ai_assistant_providers.dart';
import '../widgets/ai_markdown_text.dart';
import '../widgets/ai_recommendation_card.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _askInChat(String prompt) {
    _tabController.animateTo(0);
    ref.read(aiChatProvider.notifier).sendMessage(prompt);
  }

  void _openProfileSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _ReadingProfileSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(aiChatProvider.select((s) => s.mode));

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.aiAccent,
              size: 20,
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text('AI Assistant', overflow: TextOverflow.ellipsis),
            ),
            if (mode != null) ...[
              const SizedBox(width: 8),
              StatusBadge(
                label: mode == 'live_ai' ? 'Live AI' : 'Smart Catalog',
                tone: BadgeTone.ai,
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reading preferences',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openProfileSheet,
          ),
          IconButton(
            tooltip: 'Clear chat',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => ref.read(aiChatProvider.notifier).clear(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.aiAccent,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.aiAccent,
          tabs: const [
            Tab(icon: Icon(Icons.chat_bubble_outline_rounded), text: 'Chat'),
            Tab(icon: Icon(Icons.recommend_outlined), text: 'For You'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ChatTab(onAskPrompt: _askInChat),
          _RecommendationsTab(
            onAskPrompt: _askInChat,
            onOpenProfile: _openProfileSheet,
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Chat Tab
// -----------------------------------------------------------------------------

class _ChatTab extends ConsumerStatefulWidget {
  const _ChatTab({required this.onAskPrompt});

  final ValueChanged<String> onAskPrompt;

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  static const _quickPrompts = [
    'I want to learn Flutter from zero',
    'I like business and psychology',
    'What books are available now?',
    'When are my books due?',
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
    final lastMessage =
        chatState.messages.isNotEmpty ? chatState.messages.last : null;
    final activeChips = chatState.messages.length <= 1
        ? _quickPrompts
        : (!chatState.isSending &&
                lastMessage != null &&
                !lastMessage.isUser &&
                !lastMessage.isError &&
                lastMessage.suggestions.isNotEmpty
            ? lastMessage.suggestions
            : const <String>[]);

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
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            itemCount: chatState.messages.length + (chatState.isSending ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= chatState.messages.length) {
                return const _TypingBubble();
              }
              final msg = chatState.messages[index];
              return _MessageBubble(
                key: ValueKey('msg_${index}_${msg.timestamp.microsecondsSinceEpoch}'),
                message: msg,
                onAskAbout: (rec) => widget.onAskPrompt(
                  'Tell me more about "${rec.title}" by ${rec.author}. Who is it best for?',
                ),
                onFindSimilar: (rec) => widget.onAskPrompt(
                  'Find books similar to "${rec.title}"',
                ),
              );
            },
          ),
        ),
        if (activeChips.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: activeChips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final prompt = activeChips[index];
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
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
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
                      hintText: 'Ask about books, learning paths, or loans...',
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
  const _MessageBubble({
    super.key,
    required this.message,
    required this.onAskAbout,
    required this.onFindSimilar,
  });

  final ChatMessage message;
  final ValueChanged<BookRecommendation> onAskAbout;
  final ValueChanged<BookRecommendation> onFindSimilar;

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
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * (isUser ? 0.82 : 0.92),
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              child: isUser || message.isError
                  ? Text(
                      message.content,
                      style: TextStyle(
                        color: fgColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    )
                  : AiMarkdownText(
                      text: message.content,
                      baseColor: fgColor,
                      isDark: isDark,
                    ),
            ),
            if (!isUser && !message.isError && message.matchedBooks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    for (final book in message.matchedBooks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AiRecommendationCard(
                          key: ValueKey('chat_card_${book.title}_${book.id}'),
                          recommendation: book.toRecommendation(),
                          compact: true,
                          onAskAbout: onAskAbout,
                          onFindSimilar: onFindSimilar,
                        ),
                      ),
                  ],
                ),
              ),
          ],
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
              'Searching verified books...',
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
// Recommendations Tab ("For You")
// -----------------------------------------------------------------------------

class _RecommendationsTab extends ConsumerStatefulWidget {
  const _RecommendationsTab({
    required this.onAskPrompt,
    required this.onOpenProfile,
  });

  final ValueChanged<String> onAskPrompt;
  final VoidCallback onOpenProfile;

  @override
  ConsumerState<_RecommendationsTab> createState() =>
      _RecommendationsTabState();
}

class _RecommendationsTabState extends ConsumerState<_RecommendationsTab> {
  final _prefsController = TextEditingController();

  static const _topicSuggestions = [
    'Learn Flutter from zero',
    'Business and psychology',
    'Intermediate programming',
    'Database systems',
  ];

  @override
  void dispose() {
    _prefsController.dispose();
    super.dispose();
  }

  void _refresh([String? topic, bool force = false]) {
    if (topic != null) {
      _prefsController.text = topic;
    }
    ref
        .read(recommendationsProvider.notifier)
        .fetch(preferences: _prefsController.text, forceRefresh: force);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final recsAsync = ref.watch(recommendationsProvider);
    final profile = ref.watch(
      libraryPreferencesProvider.select((s) => s.recommendationProfile),
    );

    return RefreshIndicator(
      onRefresh: () => ref
          .read(recommendationsProvider.notifier)
          .fetch(preferences: _prefsController.text, forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Personalize Recommendations',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.onOpenProfile,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('Profile'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.aiAccent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  if (profile.hasAnyPreference) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (profile.difficultyLevel != null)
                          StatusBadge(
                            label: 'Level: ${profile.difficultyLevel}',
                            tone: BadgeTone.info,
                          ),
                        for (final g in profile.preferredGenres.take(3))
                          StatusBadge(label: g, tone: BadgeTone.ai),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _prefsController,
                          textInputAction: TextInputAction.search,
                          onChanged: (v) => ref
                              .read(recommendationsProvider.notifier)
                              .searchDebounced(v),
                          onSubmitted: (_) => _refresh(),
                          decoration: const InputDecoration(
                            hintText: 'Topics, goals, genres, or authors...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => _refresh(null, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.aiAccent,
                          minimumSize: const Size(56, 48),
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
          const SizedBox(height: 14),
          recsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: AppColors.aiAccent),
                    SizedBox(height: 12),
                    Text('Finding verified books for you...'),
                  ],
                ),
              ),
            ),
            error: (e, _) => ErrorState(
              message: e.toString(),
              onRetry: () => _refresh(null, true),
            ),
            data: (state) {
              final data = state.response;
              if (data.recommendations.isEmpty) {
                return const EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'No verified matches yet',
                  message:
                      'Try a broader topic or adjust your reading preferences.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (data.basedOnHistory)
                        const StatusBadge(
                          label: 'Based on your borrowing history',
                          tone: BadgeTone.ai,
                          icon: Icons.history_rounded,
                        ),
                      if (data.isFromCache)
                        const StatusBadge(
                          label: 'Cached',
                          tone: BadgeTone.neutral,
                          icon: Icons.bolt_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final rec in data.recommendations) ...[
                    AiRecommendationCard(
                      key: ValueKey('rec_${rec.uniqueKey}'),
                      recommendation: rec,
                      onAskAbout: (book) => widget.onAskPrompt(
                        'Tell me more about "${book.title}" by ${book.author}. Who is it best for?',
                      ),
                      onFindSimilar: (book) => widget.onAskPrompt(
                        'Find books similar to "${book.title}"',
                      ),
                      onFeedback: (book, type) {
                        if (type == AiFeedbackType.notInterested ||
                            type == AiFeedbackType.disliked ||
                            type == AiFeedbackType.alreadyRead) {
                          ref
                              .read(recommendationsProvider.notifier)
                              .removeRecommendationLocally(book.uniqueKey);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Saved "${type.label}" — future recommendations will adapt.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (state.loadMoreError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        state.loadMoreError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  if (state.hasMore)
                    Center(
                      child: state.isLoadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.aiAccent,
                              ),
                            )
                          : OutlinedButton.icon(
                              onPressed: () => ref
                                  .read(recommendationsProvider.notifier)
                                  .loadMore(),
                              icon: const Icon(Icons.expand_more_rounded),
                              label: const Text('Load more recommendations'),
                            ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: Text(
                          'Showing ${data.recommendations.length} verified recommendations',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Reading Preferences Bottom Sheet
// -----------------------------------------------------------------------------

class _ReadingProfileSheet extends ConsumerStatefulWidget {
  const _ReadingProfileSheet();

  @override
  ConsumerState<_ReadingProfileSheet> createState() =>
      _ReadingProfileSheetState();
}

class _ReadingProfileSheetState extends ConsumerState<_ReadingProfileSheet> {
  static const _genreOptions = [
    'Software Engineering',
    'Computer Science',
    'Artificial Intelligence',
    'Database Systems',
    'Business',
    'Psychology',
    'Mobile Development',
    'Science & Technology',
    'Fiction',
    'History',
  ];

  static const _difficultyOptions = ['Beginner', 'Intermediate', 'Advanced'];

  late Set<String> _genres;
  String? _difficulty;
  late final TextEditingController _goalController;
  late final TextEditingController _authorsController;

  @override
  void initState() {
    super.initState();
    final profile =
        ref.read(libraryPreferencesProvider).recommendationProfile;
    _genres = Set<String>.from(profile.preferredGenres);
    _difficulty = profile.difficultyLevel;
    _goalController = TextEditingController(text: profile.learningGoal);
    _authorsController =
        TextEditingController(text: profile.preferredAuthors.join(', '));
  }

  @override
  void dispose() {
    _goalController.dispose();
    _authorsController.dispose();
    super.dispose();
  }

  void _save() {
    final authors = _authorsController.text
        .split(',')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();

    ref.read(libraryPreferencesProvider.notifier).updateRecommendationProfile(
          RecommendationProfile(
            preferredGenres: _genres.toList(),
            difficultyLevel: _difficulty,
            learningGoal: _goalController.text.trim(),
            preferredAuthors: authors,
          ),
        );
    ref.read(recommendationsProvider.notifier).fetch(forceRefresh: true);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'AI Reading Preferences',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Knowledge / Difficulty Level',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final level in _difficultyOptions)
                    ChoiceChip(
                      label: Text(level),
                      selected: _difficulty == level,
                      onSelected: (selected) {
                        setState(() {
                          _difficulty = selected ? level : null;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Favorite Genres',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final genre in _genreOptions)
                    FilterChip(
                      label: Text(genre, style: const TextStyle(fontSize: 12)),
                      selected: _genres.contains(genre),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _genres.add(genre);
                          } else {
                            _genres.remove(genre);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _goalController,
                decoration: const InputDecoration(
                  labelText: 'Learning goal (optional)',
                  hintText: 'e.g., Build production Flutter apps',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _authorsController,
                decoration: const InputDecoration(
                  labelText: 'Preferred authors (comma-separated)',
                  hintText: 'e.g., Martin Fowler, Don Norman',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.aiAccent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save & Personalize'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
