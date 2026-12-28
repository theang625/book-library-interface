import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/catalog_providers.dart';

class AiSummaryCard extends ConsumerWidget {
  const AiSummaryCard({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryAsync = ref.watch(bookAiSummaryProvider(bookId));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF231842)
            : AppColors.aiAccentSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.aiAccent.withValues(alpha: isDark ? 0.45 : 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: isDark ? const Color(0xFFD8B4FE) : AppColors.aiAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI Summary & Insights',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (summaryAsync.hasValue && summaryAsync.value != null)
                TextButton.icon(
                  onPressed: () => ref
                      .read(bookAiSummaryProvider(bookId).notifier)
                      .generate(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Regenerate'),
                  style: TextButton.styleFrom(
                    foregroundColor:
                        isDark ? const Color(0xFFD8B4FE) : AppColors.aiAccent,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          summaryAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.aiAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Generating synopsis, key themes, and reader insights...',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            error: (error, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error.toString(),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? const Color(0xFFFCA5A5) : AppColors.error,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => ref
                      .read(bookAiSummaryProvider(bookId).notifier)
                      .generate(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Try again'),
                ),
              ],
            ),
            data: (summary) {
              if (summary == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Get an instant AI-powered synopsis, key themes, target audience, and difficulty level for this book.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => ref
                          .read(bookAiSummaryProvider(bookId).notifier)
                          .generate(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.aiAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Generate AI Summary'),
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.synopsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (summary.keyThemes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Key Themes',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final theme in summary.keyThemes)
                          StatusBadge(label: theme, tone: BadgeTone.ai),
                      ],
                    ),
                  ],
                  if (summary.targetAudience != null ||
                      summary.difficultyLevel != null) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        if (summary.difficultyLevel != null &&
                            summary.difficultyLevel!.isNotEmpty)
                          _MetaItem(
                            icon: Icons.signal_cellular_alt_rounded,
                            label: 'Level',
                            value: summary.difficultyLevel!,
                            isDark: isDark,
                          ),
                        if (summary.targetAudience != null &&
                            summary.targetAudience!.isNotEmpty)
                          _MetaItem(
                            icon: Icons.groups_outlined,
                            label: 'Audience',
                            value: summary.targetAudience!,
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: isDark ? const Color(0xFFD8B4FE) : AppColors.aiAccent,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '$label: $value',
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
