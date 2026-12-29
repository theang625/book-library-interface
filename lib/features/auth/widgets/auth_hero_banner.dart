import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

class AuthHeroBanner extends StatelessWidget {
  const AuthHeroBanner({
    super.key,
    this.eyebrow = 'MEMBER PORTAL',
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 16, 22),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkPrimaryContainer.withValues(alpha: 0.35)
            : AppColors.container,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: isDark ? AppColors.darkPrimary : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 25,
                    height: 1.15,
                    letterSpacing: -0.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    height: 1.45,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _OpenBookIllustration(isDark: isDark),
        ],
      ),
    );
  }
}

class _OpenBookIllustration extends StatelessWidget {
  const _OpenBookIllustration({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      height: 68,
      child: CustomPaint(
        painter: _OpenBookPainter(isDark: isDark),
      ),
    );
  }
}

class _OpenBookPainter extends CustomPainter {
  const _OpenBookPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(-8 * math.pi / 180);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final w = size.width;
    final h = size.height;

    // Soft shadow under the book
    final shadowPaint = Paint()
      ..color = (isDark ? Colors.black : const Color(0xFF3F51B5))
          .withValues(alpha: isDark ? 0.30 : 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.82),
        width: w * 0.78,
        height: h * 0.18,
      ),
      shadowPaint,
    );

    // Indigo outer book cover
    final coverPath = Path()
      ..moveTo(w * 0.08, h * 0.25)
      ..lineTo(w * 0.1, h * 0.76)
      ..quadraticBezierTo(w * 0.31, h * 0.72, w * 0.50, h * 0.80)
      ..quadraticBezierTo(w * 0.69, h * 0.72, w * 0.90, h * 0.74)
      ..lineTo(w * 0.91, h * 0.23)
      ..quadraticBezierTo(w * 0.70, h * 0.26, w * 0.50, h * 0.36)
      ..quadraticBezierTo(w * 0.30, h * 0.26, w * 0.08, h * 0.25)
      ..close();

    final coverPaint = Paint()
      ..color = isDark ? const Color(0xFF5C6BC0) : AppColors.primary
      ..style = PaintingStyle.fill;
    canvas.drawPath(coverPath, coverPaint);

    // Left page (bright warm ivory)
    final leftPagePath = Path()
      ..moveTo(w * 0.11, h * 0.21)
      ..quadraticBezierTo(w * 0.32, h * 0.20, w * 0.50, h * 0.32)
      ..lineTo(w * 0.50, h * 0.74)
      ..quadraticBezierTo(w * 0.32, h * 0.64, w * 0.13, h * 0.69)
      ..close();

    final leftPagePaint = Paint()
      ..color = isDark ? const Color(0xFFF3EFE2) : const Color(0xFFFFFDF4)
      ..style = PaintingStyle.fill;
    canvas.drawPath(leftPagePath, leftPagePaint);

    // Right page (slightly warmer cream for gentle depth)
    final rightPagePath = Path()
      ..moveTo(w * 0.50, h * 0.32)
      ..quadraticBezierTo(w * 0.68, h * 0.19, w * 0.88, h * 0.18)
      ..lineTo(w * 0.87, h * 0.67)
      ..quadraticBezierTo(w * 0.68, h * 0.63, w * 0.50, h * 0.74)
      ..close();

    final rightPagePaint = Paint()
      ..color = isDark ? const Color(0xFFE7E2D2) : const Color(0xFFF5F1DF)
      ..style = PaintingStyle.fill;
    canvas.drawPath(rightPagePath, rightPagePaint);

    // Subtle spine crease
    final spinePaint = Paint()
      ..color = const Color(0xFFC5C5D4).withValues(alpha: 0.75)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.50, h * 0.32),
      Offset(w * 0.50, h * 0.74),
      spinePaint,
    );

    // Subtle text lines on left page
    final linePaint = Paint()
      ..color = const Color(0xFFC5C5D4).withValues(alpha: 0.75)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.19, h * 0.33),
      Offset(w * 0.41, h * 0.37),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.19, h * 0.44),
      Offset(w * 0.41, h * 0.48),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.20, h * 0.55),
      Offset(w * 0.35, h * 0.575),
      linePaint,
    );

    // Bookmark ribbon on bottom right
    final ribbonPath = Path()
      ..moveTo(w * 0.67, h * 0.64)
      ..lineTo(w * 0.77, h * 0.63)
      ..lineTo(w * 0.77, h * 0.89)
      ..lineTo(w * 0.72, h * 0.83)
      ..lineTo(w * 0.67, h * 0.89)
      ..close();

    final ribbonPaint = Paint()
      ..color = isDark ? const Color(0xFF9FA8DA) : const Color(0xFF8C97E2)
      ..style = PaintingStyle.fill;
    canvas.drawPath(ribbonPath, ribbonPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OpenBookPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}
