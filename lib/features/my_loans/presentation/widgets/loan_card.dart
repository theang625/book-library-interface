import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../../catalog/presentation/screens/book_reader_screen.dart';
import '../../domain/models/my_loan_model.dart';

class LoanCard extends StatelessWidget {
  final MyLoanModel loan;
  final VoidCallback? onTap;

  const LoanCard({super.key, required this.loan, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF1A1E2E) : AppColors.surface;
    final borderColor = loan.isOverdue
        ? (isDark
              ? const Color(0xFF7F1D1D)
              : AppColors.errorBorderSoft)
        : (isDark ? const Color(0xFF2B3147) : AppColors.borderFaint);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: loan.isOverdue ? 1.2 : 1),
        boxShadow: isDark ? null : AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap ?? () => _showLoanDetailSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BookCoverThumb(loan: loan),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  loan.bookTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StatusBadge(loan: loan),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            loan.bookAuthors,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _BarcodePill(barcode: loan.barcode),
                              _CategoryPill(category: loan.categoryName),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF131726)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Borrowed ${loan.formattedBorrowedAt}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: Text(
                              loan.dueLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                                color: _dueTextColor(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!loan.isReturned) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: loan.loanProgress,
                            minHeight: 5,
                            backgroundColor: isDark
                                ? const Color(0xFF252B42)
                                : AppColors.progressTrack,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              loan.isOverdue
                                  ? AppColors.error
                                  : (loan.daysRemaining <= 2
                                        ? const Color(0xFFD97706)
                                        : AppColors.primary),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _dueTextColor(bool isDark) {
    if (loan.isReturned) {
      return isDark ? const Color(0xFF4ADE80) : AppColors.success;
    }
    if (loan.isOverdue) {
      return isDark ? const Color(0xFFF87171) : AppColors.error;
    }
    if (loan.daysRemaining <= 2) {
      return isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    }
    return isDark ? const Color(0xFF93C5FD) : AppColors.primary;
  }

  void _openBookReader(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookReaderScreen(
          args: BookReaderArgs(
            bookId: loan.bookId,
            title: loan.bookTitle,
            authors: loan.bookAuthors,
            isbn: loan.isbn,
            googleBookId: loan.googleBookId,
            description: loan.description,
            categoryName: loan.categoryName,
            coverUrl: loan.coverUrl,
          ),
        ),
      ),
    );
  }

  void _showLoanDetailSheet(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _BookCoverThumb(loan: loan, width: 58, height: 82),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatusBadge(loan: loan),
                          const SizedBox(height: 6),
                          Text(
                            loan.bookTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            loan.bookAuthors,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _DetailRow(
                  icon: Icons.qr_code_2_rounded,
                  label: 'Copy Barcode',
                  value: loan.barcode,
                  isMono: true,
                ),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Shelf Location',
                  value: loan.shelfLocation,
                ),
                _DetailRow(
                  icon: Icons.verified_outlined,
                  label: 'Copy Condition',
                  value:
                      loan.copyCondition[0].toUpperCase() +
                      loan.copyCondition.substring(1),
                ),
                _DetailRow(
                  icon: Icons.event_available_rounded,
                  label: 'Borrowed On',
                  value: loan.formattedBorrowedAt,
                ),
                _DetailRow(
                  icon: Icons.event_rounded,
                  label: loan.isReturned ? 'Returned On' : 'Due Date',
                  value: loan.isReturned
                      ? (loan.formattedReturnedAt ?? loan.formattedDueAt)
                      : '${loan.formattedDueAt} (${loan.dueLabel})',
                  highlightError: loan.isOverdue,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          _openBookReader(context);
                        },
                        icon: const Icon(Icons.auto_stories_outlined, size: 18),
                        label: const Text(
                          'Read Book',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Done',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BookCoverThumb extends StatelessWidget {
  final MyLoanModel loan;
  final double width;
  final double height;

  const _BookCoverThumb({
    required this.loan,
    this.width = 62,
    this.height = 88,
  });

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
          colors: [
            loan.coverAccent,
            loan.coverAccent.withValues(alpha: 0.72),
          ],
        ),
        boxShadow: AppShadows.bookCover,
      ),
      clipBehavior: Clip.antiAlias,
      child: loan.coverUrl != null && loan.coverUrl!.isNotEmpty
          ? Image.network(
              loan.coverUrl!,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _placeholderCover(),
              errorBuilder: (_, _, _) => _placeholderCover(),
            )
          : _placeholderCover(),
    );
  }

  Widget _placeholderCover() {
    final initials = loan.bookTitle
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: 6,
            color: Colors.black.withValues(alpha: 0.18),
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final MyLoanModel loan;

  const _StatusBadge({required this.loan});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bg;
    final Color fg;
    final String text;
    final IconData icon;

    switch (loan.status) {
      case LoanStatus.borrowed:
        bg = isDark ? const Color(0xFF1E3A8A) : AppColors.infoSoft;
        fg = isDark ? const Color(0xFFBFDBFE) : AppColors.onInfoSoft;
        text = 'Borrowed';
        icon = Icons.schedule_rounded;
      case LoanStatus.overdue:
        bg = isDark ? const Color(0xFF7F1D1D) : AppColors.errorSoft;
        fg = isDark ? const Color(0xFFFECACA) : AppColors.onErrorSoft;
        text = 'Overdue';
        icon = Icons.warning_amber_rounded;
      case LoanStatus.returned:
        bg = isDark ? const Color(0xFF14532D) : AppColors.successSoft;
        fg = isDark ? const Color(0xFFBBF7D0) : AppColors.onSuccessSoft;
        text = 'Returned';
        icon = Icons.check_circle_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarcodePill extends StatelessWidget {
  final String barcode;

  const _BarcodePill({required this.barcode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252B42) : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        barcode,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFCBD5E1) : AppColors.text,
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String category;

  const _CategoryPill({required this.category});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF134E4A)
            : AppColors.accentSoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        category,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFF99F6E4) : AppColors.onAccentSoft,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isMono;
  final bool highlightError;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMono = false,
    this.highlightError = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: highlightError
                ? AppColors.error
                : (isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: isMono ? 'monospace' : null,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: highlightError
                    ? AppColors.error
                    : (isDark ? const Color(0xFFF1F5F9) : AppColors.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
