import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../domain/models/inventory_model.dart';

class InventoryBookCard extends StatelessWidget {
  final BookInventoryModel book;
  final VoidCallback onTap;

  const InventoryBookCard({
    super.key,
    required this.book,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF1A1E2E) : AppColors.surface;
    final borderColor = book.hasDamaged
        ? (isDark ? const Color(0xFF7F1D1D) : AppColors.errorBorderSoft)
        : (isDark ? const Color(0xFF2B3147) : AppColors.borderFaint);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: book.hasDamaged ? 1.2 : 1),
        boxShadow: isDark ? null : AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BookThumb(book: book),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  book.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _AvailabilityPill(book: book),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            book.authors,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _MiniTag(
                                label: book.categoryName,
                                bg: isDark
                                    ? const Color(0xFF134E4A)
                                    : AppColors.accentSoft.withValues(
                                        alpha: 0.65,
                                      ),
                                fg: isDark
                                    ? const Color(0xFF99F6E4)
                                    : AppColors.onAccentSoft,
                              ),
                              if (book.hasDamaged)
                                _MiniTag(
                                  label:
                                      '${book.damagedCopies} Damaged',
                                  bg: isDark
                                      ? const Color(0xFF7F1D1D)
                                      : AppColors.errorSoft,
                                  fg: isDark
                                      ? const Color(0xFFFECACA)
                                      : AppColors.onErrorSoft,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Stock health bar + breakdown row
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: book.availabilityRatio,
                    minHeight: 6,
                    backgroundColor: isDark
                        ? const Color(0xFF252B42)
                        : AppColors.progressTrack,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      book.isOutOfStock
                          ? AppColors.error
                          : (book.isLowStock
                                ? const Color(0xFFD97706)
                                : AppColors.success),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          _CountDot(
                            color: AppColors.success,
                            label: '${book.availableCopies} Available',
                          ),
                          _CountDot(
                            color: AppColors.primary,
                            label: '${book.borrowedCopies} Borrowed',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Copies',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: isDark
                          ? const Color(0xFF93C5FD)
                          : AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showBookInventoryDetailSheet(
  BuildContext context,
  BookInventoryModel book,
  List<InventoryCopyItem> copies,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.88,
        builder: (context, scrollController) {
          return SafeArea(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Row(
                  children: [
                    _BookThumb(book: book, width: 54, height: 76),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            book.authors,
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                            ),
                          ),
                          if (book.isbn != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'ISBN ${book.isbn}',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Physical Copies (${copies.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _AvailabilityPill(book: book),
                  ],
                ),
                const SizedBox(height: 10),
                if (copies.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF131726)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No physical copies added for this book yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ...copies.map(
                  (copy) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF131726)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: copy.isDamaged
                            ? (isDark
                                  ? const Color(0xFF7F1D1D)
                                  : AppColors.errorBorderSoft)
                            : (isDark
                                  ? const Color(0xFF252B42)
                                  : AppColors.borderFaint),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 18,
                          color: isDark
                              ? const Color(0xFF93C5FD)
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            copy.barcode,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _ConditionBadge(condition: copy.condition),
                        const SizedBox(width: 6),
                        _MiniTag(
                          label: copy.isAvailable ? 'Available' : 'Borrowed',
                          bg: copy.isAvailable
                              ? (isDark
                                    ? const Color(0xFF14532D)
                                    : AppColors.successSoft)
                              : (isDark
                                    ? const Color(0xFF1E3A8A)
                                    : AppColors.infoSoft),
                          fg: copy.isAvailable
                              ? (isDark
                                    ? const Color(0xFFBBF7D0)
                                    : AppColors.onSuccessSoft)
                              : (isDark
                                    ? const Color(0xFFBFDBFE)
                                    : AppColors.onInfoSoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _BookThumb extends StatelessWidget {
  final BookInventoryModel book;
  final double width;
  final double height;

  const _BookThumb({required this.book, this.width = 52, this.height = 74});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [book.coverAccent, book.coverAccent.withValues(alpha: 0.72)],
        ),
        boxShadow: AppShadows.bookCover,
      ),
      clipBehavior: Clip.antiAlias,
      child: book.coverUrl != null && book.coverUrl!.isNotEmpty
          ? Image.network(
              book.coverUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.menu_book_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            )
          : const Center(
              child: Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
    );
  }
}

class _AvailabilityPill extends StatelessWidget {
  final BookInventoryModel book;

  const _AvailabilityPill({required this.book});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg;
    final Color fg;

    if (book.isOutOfStock) {
      bg = isDark ? const Color(0xFF7F1D1D) : AppColors.errorSoft;
      fg = isDark ? const Color(0xFFFECACA) : AppColors.onErrorSoft;
    } else if (book.isLowStock) {
      bg = isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFDE68A) : const Color(0xFFB45309);
    } else {
      bg = isDark ? const Color(0xFF14532D) : AppColors.successSoft;
      fg = isDark ? const Color(0xFFBBF7D0) : AppColors.onSuccessSoft;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${book.availableCopies}/${book.totalCopies} avail',
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ConditionBadge extends StatelessWidget {
  final String condition;

  const _ConditionBadge({required this.condition});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg) = switch (condition) {
      'new' => (
        isDark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE),
        isDark ? const Color(0xFFBFDBFE) : const Color(0xFF1D4ED8),
      ),
      'good' => (
        isDark ? const Color(0xFF14532D) : AppColors.successSoft,
        isDark ? const Color(0xFFBBF7D0) : AppColors.onSuccessSoft,
      ),
      'fair' => (
        isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7),
        isDark ? const Color(0xFFFDE68A) : const Color(0xFFB45309),
      ),
      _ => (
        isDark ? const Color(0xFF7F1D1D) : AppColors.errorSoft,
        isDark ? const Color(0xFFFECACA) : AppColors.onErrorSoft,
      ),
    };

    return _MiniTag(
      label: condition[0].toUpperCase() + condition.substring(1),
      bg: bg,
      fg: fg,
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _MiniTag({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _CountDot extends StatelessWidget {
  final Color color;
  final String label;

  const _CountDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
