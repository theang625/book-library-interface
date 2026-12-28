import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../domain/models/book_copy_model.dart';

class CopyCard extends StatelessWidget {
  final BookCopyItemModel copy;
  final VoidCallback onViewBarcode;

  const CopyCard({
    super.key,
    required this.copy,
    required this.onViewBarcode,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1A1E2E) : AppColors.surface;
    final borderColor = copy.isDamaged
        ? (isDark ? const Color(0xFF7F1D1D) : AppColors.errorBorderSoft)
        : (isDark ? const Color(0xFF2B3147) : AppColors.borderFaint);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: copy.isDamaged ? 1.2 : 1),
        boxShadow: isDark ? null : AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onViewBarcode,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                _CopyBookThumb(copy: copy),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Prominent barcode tag
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF252B42)
                              : AppColors.primarySoft.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          copy.barcode,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? const Color(0xFFBFDBFE)
                                : AppColors.onPrimarySoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        copy.bookTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        copy.bookAuthors,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
                          _ConditionPill(condition: copy.condition),
                          _AvailabilityPill(isAvailable: copy.isAvailable),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'View Barcode',
                  onPressed: onViewBarcode,
                  style: IconButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF252B42)
                        : AppColors.surfaceMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    Icons.qr_code_2_rounded,
                    color: isDark ? const Color(0xFF93C5FD) : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showBarcodePreviewSheet(
  BuildContext context,
  BookCopyItemModel copy,
  String barcodeValue,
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
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                copy.bookTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                copy.bookAuthors,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),

              // Printable white barcode label card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderFaint),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  children: [
                    const Text(
                      'LIBRARYHUB PHYSICAL COPY LABEL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 76,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _BarcodeBarsPainter(barcodeValue),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      barcodeValue,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ConditionPill(condition: copy.condition),
                  const SizedBox(width: 8),
                  _AvailabilityPill(isAvailable: copy.isAvailable),
                ],
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: barcodeValue),
                        );
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            content: Text('Copied $barcodeValue to clipboard'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy Code'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            content: Text(
                              'Ready to print label $barcodeValue',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: const Text(
                        'Print Label',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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

class _BarcodeBarsPainter extends CustomPainter {
  final String code;

  _BarcodeBarsPainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0F172A);
    final units = <int>[2, 1, 2, 1]; // Start guard
    for (final rune in code.runes) {
      units.add((rune % 3) + 1);
      units.add(((rune >> 2) % 2) + 1);
      units.add(((rune >> 4) % 3) + 1);
      units.add(1);
    }
    units.addAll([2, 1, 2]); // End guard

    final totalUnits = units.fold<int>(0, (sum, w) => sum + w);
    final unitWidth = size.width / totalUnits;
    double x = 0;

    for (int i = 0; i < units.length; i++) {
      final w = units[i] * unitWidth;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodeBarsPainter oldDelegate) =>
      oldDelegate.code != code;
}

class _CopyBookThumb extends StatelessWidget {
  final BookCopyItemModel copy;

  const _CopyBookThumb({required this.copy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [copy.coverAccent, copy.coverAccent.withValues(alpha: 0.72)],
        ),
        boxShadow: AppShadows.bookCover,
      ),
      clipBehavior: Clip.antiAlias,
      child: copy.coverUrl != null && copy.coverUrl!.isNotEmpty
          ? Image.network(
              copy.coverUrl!,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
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

class _ConditionPill extends StatelessWidget {
  final String condition;

  const _ConditionPill({required this.condition});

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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        condition[0].toUpperCase() + condition.substring(1),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _AvailabilityPill extends StatelessWidget {
  final bool isAvailable;

  const _AvailabilityPill({required this.isAvailable});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isAvailable
        ? (isDark ? const Color(0xFF14532D) : AppColors.successSoft)
        : (isDark ? const Color(0xFF1E3A8A) : AppColors.infoSoft);
    final fg = isAvailable
        ? (isDark ? const Color(0xFFBBF7D0) : AppColors.onSuccessSoft)
        : (isDark ? const Color(0xFFBFDBFE) : AppColors.onInfoSoft);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isAvailable ? 'Available' : 'Borrowed',
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
