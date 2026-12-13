import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../domain/models/book.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasAvailability =
        book.availableCopies != null && book.totalCopies != null;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BookCoverPlaceholder(title: book.title),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.authors,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (book.category != null)
                          StatusBadge(
                            label: book.category!.name,
                            tone: BadgeTone.neutral,
                          ),
                        if (hasAvailability)
                          StatusBadge(
                            label:
                                '${book.availableCopies}/${book.totalCopies} available',
                            tone: book.availableCopies! > 0
                                ? BadgeTone.success
                                : BadgeTone.warning,
                          ),
                        if (book.isbn != null && book.isbn!.isNotEmpty)
                          Text(
                            'ISBN ${book.isbn}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookCoverPlaceholder extends StatelessWidget {
  const _BookCoverPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = [
      const Color(0xFF1E3A5F),
      const Color(0xFF0F766E),
      const Color(0xFF4338CA),
      const Color(0xFF0369A1),
      const Color(0xFF6D28D9),
    ];
    final color = palette[title.hashCode.abs() % palette.length];
    final initial = title.isNotEmpty ? title[0].toUpperCase() : 'B';

    return Container(
      width: 52,
      height: 74,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
