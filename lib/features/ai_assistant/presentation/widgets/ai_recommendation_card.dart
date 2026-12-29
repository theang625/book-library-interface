import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/storage/library_preferences_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/book_cover_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../domain/models/ai_models.dart';

/// Professional recommendation card shared by both AI Chat and the "For You" tab.
class AiRecommendationCard extends ConsumerWidget {
  const AiRecommendationCard({
    super.key,
    required this.recommendation,
    this.onAskAbout,
    this.onFindSimilar,
    this.onFeedback,
    this.compact = false,
  });

  final BookRecommendation recommendation;
  final ValueChanged<BookRecommendation>? onAskAbout;
  final ValueChanged<BookRecommendation>? onFindSimilar;
  final void Function(BookRecommendation rec, AiFeedbackType type)? onFeedback;
  final bool compact;

  void _openDetails(BuildContext context) {
    if (recommendation.isCatalogBook) {
      context.push('/books/${recommendation.bookId}');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ExternalBookSheet(
        recommendation: recommendation,
        onAskAbout: onAskAbout,
        onFindSimilar: onFindSimilar,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final bookKey = recommendation.uniqueKey;
    final isFav = ref.watch(
      libraryPreferencesProvider.select((s) => s.isFavorite(bookKey)),
    );
    final inReadingList = ref.watch(
      libraryPreferencesProvider.select((s) => s.isInReadingList(bookKey)),
    );
    final feedbackType = ref.watch(
      libraryPreferencesProvider.select((s) => s.feedbackTypeFor(bookKey)),
    );

    final hasAvailability = recommendation.inCatalog &&
        recommendation.totalCopies != null &&
        recommendation.totalCopies! > 0;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCoverWidget(
                    title: recommendation.title,
                    author: recommendation.author,
                    coverUrl: recommendation.coverUrl,
                    isbn: recommendation.isbn,
                    googleBookId: recommendation.googleBookId,
                    width: compact ? 58 : 70,
                    height: compact ? 86 : 104,
                    borderRadius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: [
                            if (recommendation.learningOrder != null)
                              StatusBadge(
                                label: 'Step ${recommendation.learningOrder}',
                                tone: BadgeTone.info,
                              ),
                            StatusBadge(
                              label: recommendation.genre,
                              tone: BadgeTone.ai,
                            ),
                            if (recommendation.difficultyLevel != null &&
                                recommendation.difficultyLevel!.isNotEmpty)
                              StatusBadge(
                                label: recommendation.difficultyLevel!,
                                tone: _difficultyTone(
                                  recommendation.difficultyLevel!,
                                ),
                              ),
                            if (recommendation.rating != null)
                              StatusBadge(
                                label:
                                    '★ ${recommendation.rating!.toStringAsFixed(1)}',
                                tone: BadgeTone.warning,
                              ),
                            if (hasAvailability)
                              StatusBadge(
                                label: (recommendation.availableCopies ?? 0) > 0
                                    ? '${recommendation.availableCopies}/${recommendation.totalCopies} avail'
                                    : 'Checked out',
                                tone: (recommendation.availableCopies ?? 0) > 0
                                    ? BadgeTone.success
                                    : BadgeTone.warning,
                              )
                            else if (!recommendation.inCatalog)
                              const StatusBadge(
                                label: 'Verified API',
                                tone: BadgeTone.neutral,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          recommendation.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 14 : 15,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          recommendation.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                        if (recommendation.description != null &&
                            recommendation.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            recommendation.description!.trim(),
                            maxLines: compact ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.38,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (recommendation.reason.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.aiAccentSoft.withValues(
                      alpha: isDark ? 0.18 : 0.55,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: isDark
                            ? const Color(0xFFD8B4FE)
                            : AppColors.aiAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          recommendation.reason.replaceAll('**', ''),
                          style: TextStyle(
                            fontSize: 12.2,
                            height: 1.35,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              // Primary action buttons
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniActionButton(
                    icon: Icons.visibility_outlined,
                    label: 'Details',
                    isDark: isDark,
                    onTap: () => _openDetails(context),
                  ),
                  _MiniActionButton(
                    icon: isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    label: isFav ? 'Favorited' : 'Favorite',
                    isDark: isDark,
                    active: isFav,
                    activeColor: const Color(0xFFE11D48),
                    onTap: () {
                      ref
                          .read(libraryPreferencesProvider.notifier)
                          .toggleFavoriteEntry(recommendation.toSavedEntry());
                    },
                  ),
                  _MiniActionButton(
                    icon: inReadingList
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    label: inReadingList ? 'In List' : 'Reading List',
                    isDark: isDark,
                    active: inReadingList,
                    activeColor: AppColors.primary,
                    onTap: () {
                      ref
                          .read(libraryPreferencesProvider.notifier)
                          .toggleReadingListEntry(
                            recommendation.toSavedEntry(),
                          );
                    },
                  ),
                  if (onFindSimilar != null)
                    _MiniActionButton(
                      icon: Icons.explore_outlined,
                      label: 'Similar',
                      isDark: isDark,
                      onTap: () => onFindSimilar!(recommendation),
                    ),
                  if (onAskAbout != null)
                    _MiniActionButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'Ask AI',
                      isDark: isDark,
                      onTap: () => onAskAbout!(recommendation),
                    ),
                ],
              ),
              // Feedback row
              if (!compact || onFeedback != null) ...[
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _FeedbackPill(
                      icon: Icons.thumb_up_outlined,
                      selectedIcon: Icons.thumb_up_rounded,
                      label: 'Like',
                      selected: feedbackType == AiFeedbackType.liked.apiValue,
                      color: AppColors.success,
                      isDark: isDark,
                      onTap: () => _handleFeedback(ref, AiFeedbackType.liked),
                    ),
                    _FeedbackPill(
                      icon: Icons.thumb_down_outlined,
                      selectedIcon: Icons.thumb_down_rounded,
                      label: 'Dislike',
                      selected:
                          feedbackType == AiFeedbackType.disliked.apiValue,
                      color: AppColors.error,
                      isDark: isDark,
                      onTap: () =>
                          _handleFeedback(ref, AiFeedbackType.disliked),
                    ),
                    _FeedbackPill(
                      icon: Icons.visibility_off_outlined,
                      selectedIcon: Icons.visibility_off_rounded,
                      label: 'Not interested',
                      selected:
                          feedbackType == AiFeedbackType.notInterested.apiValue,
                      color: AppColors.warning,
                      isDark: isDark,
                      onTap: () =>
                          _handleFeedback(ref, AiFeedbackType.notInterested),
                    ),
                    _FeedbackPill(
                      icon: Icons.check_circle_outline_rounded,
                      selectedIcon: Icons.check_circle_rounded,
                      label: 'Read',
                      selected:
                          feedbackType == AiFeedbackType.alreadyRead.apiValue,
                      color: AppColors.aiAccent,
                      isDark: isDark,
                      onTap: () =>
                          _handleFeedback(ref, AiFeedbackType.alreadyRead),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _handleFeedback(WidgetRef ref, AiFeedbackType type) {
    ref.read(libraryPreferencesProvider.notifier).setRecommendationFeedback(
          bookKey: recommendation.uniqueKey,
          title: recommendation.title,
          type: type.apiValue,
        );
    onFeedback?.call(recommendation, type);
  }

  BadgeTone _difficultyTone(String difficulty) {
    return switch (difficulty.toLowerCase()) {
      'beginner' => BadgeTone.success,
      'advanced' => BadgeTone.error,
      _ => BadgeTone.info,
    };
  }
}

class _MiniActionButton extends StatelessWidget {
  const _MiniActionButton({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.active = false,
    this.activeColor,
  });

  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback onTap;
  final bool active;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final fg = active
        ? (activeColor ?? AppColors.aiAccent)
        : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary);
    final bg = active
        ? (activeColor ?? AppColors.aiAccent).withValues(alpha: 0.14)
        : (isDark ? AppColors.darkSurfaceMuted : AppColors.surfaceMuted);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackPill extends StatelessWidget {
  const _FeedbackPill({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? color
        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.5)
                : (isDark ? AppColors.darkBorder : AppColors.border),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? selectedIcon : icon, size: 13, color: fg),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExternalBookSheet extends ConsumerWidget {
  const _ExternalBookSheet({
    required this.recommendation,
    this.onAskAbout,
    this.onFindSimilar,
  });

  final BookRecommendation recommendation;
  final ValueChanged<BookRecommendation>? onAskAbout;
  final ValueChanged<BookRecommendation>? onFindSimilar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final bookKey = recommendation.uniqueKey;
    final isFav = ref.watch(
      libraryPreferencesProvider.select((s) => s.isFavorite(bookKey)),
    );
    final inList = ref.watch(
      libraryPreferencesProvider.select((s) => s.isInReadingList(bookKey)),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverWidget(
                  title: recommendation.title,
                  author: recommendation.author,
                  coverUrl: recommendation.coverUrl,
                  isbn: recommendation.isbn,
                  googleBookId: recommendation.googleBookId,
                  width: 82,
                  height: 120,
                  borderRadius: 12,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recommendation.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'by ${recommendation.author}',
                        style: TextStyle(fontSize: 13.5, color: textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: recommendation.genre,
                            tone: BadgeTone.ai,
                          ),
                          if (recommendation.difficultyLevel != null)
                            StatusBadge(
                              label: recommendation.difficultyLevel!,
                              tone: BadgeTone.info,
                            ),
                          if (recommendation.rating != null)
                            StatusBadge(
                              label:
                                  '★ ${recommendation.rating!.toStringAsFixed(1)}',
                              tone: BadgeTone.warning,
                            ),
                        ],
                      ),
                      if (recommendation.isbn != null &&
                          recommendation.isbn!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'ISBN: ${recommendation.isbn}',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (recommendation.description != null &&
                recommendation.description!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                recommendation.description!,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.48,
                  color: textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Verified external book (not yet in the local library catalog). Ask a librarian to import it via Google Books.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(libraryPreferencesProvider.notifier)
                          .toggleFavoriteEntry(recommendation.toSavedEntry());
                    },
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                    ),
                    label: Text(isFav ? 'Favorited' : 'Favorite'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(libraryPreferencesProvider.notifier)
                          .toggleReadingListEntry(
                            recommendation.toSavedEntry(),
                          );
                    },
                    icon: Icon(
                      inList
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                    label: Text(inList ? 'In List' : 'Reading List'),
                  ),
                ),
              ],
            ),
            if (onAskAbout != null || onFindSimilar != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (onFindSimilar != null)
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.pop(context);
                          onFindSimilar!(recommendation);
                        },
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('Find Similar'),
                      ),
                    ),
                  if (onAskAbout != null && onFindSimilar != null)
                    const SizedBox(width: 10),
                  if (onAskAbout != null)
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.aiAccent,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          onAskAbout!(recommendation);
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Ask AI'),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
