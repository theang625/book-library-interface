import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../../my_loans/domain/models/my_loan_model.dart';
import '../../domain/models/staff_loan_model.dart';

class StaffLoanCard extends StatelessWidget {
  final StaffLoanModel loan;
  final bool isReturning;
  final VoidCallback? onMarkReturned;

  const StaffLoanCard({
    super.key,
    required this.loan,
    this.isReturning = false,
    this.onMarkReturned,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF1A1E2E) : AppColors.surface;
    final borderColor = loan.isOverdue
        ? (isDark ? const Color(0xFF7F1D1D) : AppColors.errorBorderSoft)
        : (isDark ? const Color(0xFF2B3147) : AppColors.borderFaint);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: loan.isOverdue ? 1.2 : 1),
        boxShadow: isDark ? null : AppShadows.card,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CoverImage(loan: loan),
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
                            loan.bookTitle,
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
                        _LoanStatusPill(status: loan.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Borrower row
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: isDark ? 0.3 : 0.14,
                          ),
                          child: Text(
                            loan.borrowerName.isNotEmpty
                                ? loan.borrowerName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFF93C5FD)
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            loan.borrowerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFE2E8F0)
                                  : AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF252B42)
                                : AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            loan.barcode,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : AppColors.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Due ${loan.formattedDueAt}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: loan.isOverdue
                                  ? (isDark
                                        ? const Color(0xFFF87171)
                                        : AppColors.error)
                                  : (isDark
                                        ? const Color(0xFF94A3B8)
                                        : AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Footer: countdown + inline Mark Returned action
          Row(
            children: [
              Icon(
                loan.isOverdue
                    ? Icons.warning_amber_rounded
                    : (loan.isReturned
                          ? Icons.check_circle_outline_rounded
                          : Icons.schedule_rounded),
                size: 15,
                color: loan.isOverdue
                    ? AppColors.error
                    : (loan.isReturned
                          ? AppColors.success
                          : AppColors.primary),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  loan.dueLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: loan.isOverdue
                        ? (isDark
                              ? const Color(0xFFF87171)
                              : AppColors.error)
                        : (loan.isReturned
                              ? (isDark
                                    ? const Color(0xFF4ADE80)
                                    : AppColors.success)
                              : (isDark
                                    ? const Color(0xFF93C5FD)
                                    : AppColors.primary)),
                  ),
                ),
              ),
              if (!loan.isReturned && onMarkReturned != null)
                SizedBox(
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: isReturning ? null : onMarkReturned,
                    icon: isReturning
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.assignment_return_rounded, size: 16),
                    label: Text(
                      isReturning ? 'Saving...' : 'Mark Returned',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark
                          ? const Color(0xFF93C5FD)
                          : AppColors.primary,
                      side: BorderSide(
                        color: isDark
                            ? const Color(0xFF3B4A75)
                            : AppColors.primary.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  final StaffLoanModel loan;

  const _CoverImage({required this.loan});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 76,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [loan.coverAccent, loan.coverAccent.withValues(alpha: 0.72)],
        ),
        boxShadow: AppShadows.bookCover,
      ),
      clipBehavior: Clip.antiAlias,
      child: loan.coverUrl != null && loan.coverUrl!.isNotEmpty
          ? Image.network(
              loan.coverUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return const Center(
      child: Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
    );
  }
}

class _LoanStatusPill extends StatelessWidget {
  final LoanStatus status;

  const _LoanStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg, String label) = switch (status) {
      LoanStatus.borrowed => (
        isDark ? const Color(0xFF1E3A8A) : AppColors.infoSoft,
        isDark ? const Color(0xFFBFDBFE) : AppColors.onInfoSoft,
        'Borrowed',
      ),
      LoanStatus.overdue => (
        isDark ? const Color(0xFF7F1D1D) : AppColors.errorSoft,
        isDark ? const Color(0xFFFECACA) : AppColors.onErrorSoft,
        'Overdue',
      ),
      LoanStatus.returned => (
        isDark ? const Color(0xFF14532D) : AppColors.successSoft,
        isDark ? const Color(0xFFBBF7D0) : AppColors.onSuccessSoft,
        'Returned',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
