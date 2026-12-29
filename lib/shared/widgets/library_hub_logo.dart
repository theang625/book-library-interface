import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// LibraryHub Concept C brand logo:
/// Rounded Indigo-to-Blue gradient badge featuring the geometric open-book
/// 'LH' monogram, fanning upper pages, Teal bookmark ribbon, and a sleek
/// diagonal glass shimmer.
///
/// Pass [progress] from `0.0` to `1.0` to drive the launch animation,
/// or leave it at `1.0` for a crisp static brand badge anywhere in the app.
class LibraryHubLogo extends StatelessWidget {
  const LibraryHubLogo({
    super.key,
    this.size = 96,
    this.progress = 1.0,
    this.borderRadius,
    this.showShadow = true,
  });

  final double size;
  final double progress;
  final double? borderRadius;
  final bool showShadow;

  static double _interval(
    double value,
    double begin,
    double end, [
    Curve curve = Curves.linear,
  ]) {
    if (value <= begin) return 0.0;
    if (value >= end) return 1.0;
    final t = (value - begin) / (end - begin);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? size * 0.275;

    // Stage 1 (0.00 - 0.24): Badge fades & scales in smoothly
    final badgeFade = _interval(progress, 0.0, 0.18, Curves.easeOut);
    final badgeScale =
        0.68 + 0.32 * _interval(progress, 0.0, 0.26, Curves.easeOutBack);

    // Stage 2 (0.20 - 0.64): Closed hardcover unfolds in 3D into 'LH' monogram
    final openProgress = _interval(progress, 0.20, 0.58, Curves.easeOutCubic);
    final fanProgress = _interval(progress, 0.36, 0.66, Curves.easeOutBack);
    final bookmarkProgress =
        _interval(progress, 0.44, 0.72, Curves.easeOutBack);

    // Stage 3 (0.56 - 0.92): Diagonal glass shimmer sweep across the badge
    final shimmerProgress =
        _interval(progress, 0.56, 0.92, Curves.easeInOutCubic);

    return Opacity(
      opacity: badgeFade.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: badgeScale,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AppColors.primaryLight, // #3B82F6 Vibrant Blue
                Color(0xFF2447A6), // Mid Royal Blue
                AppColors.primary, // #1E3A8A Deep Indigo Navy
              ],
              stops: [0.0, 0.48, 1.0],
            ),
            boxShadow: showShadow
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: size * 0.26,
                      offset: Offset(0, size * 0.10),
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: CustomPaint(
              size: Size.square(size),
              painter: _LibraryHubConceptCPainter(
                openProgress: openProgress,
                fanProgress: fanProgress,
                bookmarkProgress: bookmarkProgress,
                shimmerProgress: shimmerProgress,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryHubConceptCPainter extends CustomPainter {
  const _LibraryHubConceptCPainter({
    required this.openProgress,
    required this.fanProgress,
    required this.bookmarkProgress,
    required this.shimmerProgress,
  });

  final double openProgress;
  final double fanProgress;
  final double bookmarkProgress;
  final double shimmerProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100.0;
    canvas.save();
    canvas.scale(scale, scale);

    // Subtle glossy top-right ambient highlight inside the badge
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.65, -0.75),
        radius: 1.1,
        colors: [
          Colors.white.withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100), glowPaint);

    // 1. Closed Hardcover Book (fades/rotates out as the book opens in 3D)
    if (openProgress < 0.55) {
      final closedOpacity = (1.0 - (openProgress / 0.55)).clamp(0.0, 1.0);
      final closedScaleX =
          math.cos(openProgress * math.pi * 0.85).abs().clamp(0.15, 1.0);
      _drawClosedBook(canvas, closedOpacity, closedScaleX);
    }

    // 2. Unfolding Open Book Monogram 'LH' + Cradle + Fanning Pages + Bookmark
    if (openProgress > 0.12) {
      final unfoldT = ((openProgress - 0.12) / 0.88).clamp(0.0, 1.0);
      final wingSpread = 0.22 + 0.78 * Curves.easeOutBack.transform(unfoldT);
      final contentAlpha =
          Curves.easeOut.transform((unfoldT * 1.4).clamp(0.0, 1.0));

      _drawCradleOutline(canvas, wingSpread.clamp(0.0, 1.08), contentAlpha);
      _drawUpperFanningPages(canvas, fanProgress, contentAlpha);
      _drawBookmarkRibbon(canvas, bookmarkProgress, contentAlpha);
      _drawMonogramLH(canvas, wingSpread, contentAlpha);
    }

    // 3. Diagonal Glass Shimmer Sweep across the badge
    if (shimmerProgress > 0.0 && shimmerProgress < 1.0) {
      _drawShimmerSweep(canvas, shimmerProgress);
    }

    // Subtle 1px inner border for crisp elevation
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.05),
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0.6, 0.6, 98.8, 98.8),
        const Radius.circular(27),
      ),
      rimPaint,
    );

    canvas.restore();
  }

  void _drawClosedBook(Canvas canvas, double opacity, double scaleX) {
    canvas.save();
    canvas.translate(50, 52);
    canvas.scale(scaleX, 1.0);
    canvas.translate(-50, -52);

    final coverRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(33, 25, 34, 48),
      topLeft: const Radius.circular(4),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(7),
      bottomRight: const Radius.circular(7),
    );
    canvas.drawRRect(
      coverRect,
      Paint()..color = Colors.white.withValues(alpha: 0.95 * opacity),
    );

    canvas.drawRect(
      const Rect.fromLTWH(38, 25, 2.4, 48),
      Paint()..color = AppColors.primary.withValues(alpha: 0.35 * opacity),
    );

    final pageBlock = RRect.fromRectAndRadius(
      const Rect.fromLTWH(36, 66, 29, 4.5),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(
      pageBlock,
      Paint()
        ..color = const Color(0xFFDBEAFE).withValues(alpha: 0.95 * opacity),
    );

    final tipPath = Path()
      ..moveTo(54, 70.5)
      ..lineTo(59, 70.5)
      ..lineTo(59, 78)
      ..lineTo(56.5, 75.8)
      ..lineTo(54, 78)
      ..close();
    canvas.drawPath(
      tipPath,
      Paint()..color = const Color(0xFF14B8A6).withValues(alpha: opacity),
    );

    canvas.restore();
  }

  void _drawCradleOutline(Canvas canvas, double spread, double alpha) {
    canvas.save();
    canvas.translate(50, 56);
    canvas.scale(spread, 1.0);
    canvas.translate(-50, -56);

    final cradlePath = Path()
      ..moveTo(18.5, 33.5)
      ..lineTo(18.5, 68.8)
      ..lineTo(50.0, 81.8)
      ..lineTo(81.5, 68.8)
      ..lineTo(81.5, 33.5);

    final cradlePaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.45 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(cradlePath, cradlePaint);
    canvas.restore();
  }

  void _drawUpperFanningPages(Canvas canvas, double fanT, double alpha) {
    if (fanT <= 0.01) return;
    final clamped = fanT.clamp(0.0, 1.15);

    canvas.save();
    canvas.translate(50, 36);
    canvas.scale(0.4 + 0.6 * clamped.clamp(0.0, 1.05), clamped);
    canvas.translate(-50, -36);

    final lowerPagePaint = Paint()
      ..color = const Color(0xFFDBEAFE).withValues(alpha: 0.88 * alpha);
    final upperPagePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.98 * alpha);

    final leftLower = Path()
      ..moveTo(48.5, 38.0)
      ..lineTo(26.5, 27.5)
      ..lineTo(28.6, 24.4)
      ..lineTo(48.5, 34.4)
      ..close();
    final rightLower = Path()
      ..moveTo(51.5, 38.0)
      ..lineTo(73.5, 27.5)
      ..lineTo(71.4, 24.4)
      ..lineTo(51.5, 34.4)
      ..close();

    final leftUpper = Path()
      ..moveTo(48.5, 33.0)
      ..lineTo(31.5, 21.0)
      ..lineTo(34.0, 18.2)
      ..lineTo(48.5, 29.4)
      ..close();
    final rightUpper = Path()
      ..moveTo(51.5, 33.0)
      ..lineTo(68.5, 21.0)
      ..lineTo(66.0, 18.2)
      ..lineTo(51.5, 29.4)
      ..close();

    canvas.drawPath(leftLower, lowerPagePaint);
    canvas.drawPath(rightLower, lowerPagePaint);
    canvas.drawPath(leftUpper, upperPagePaint);
    canvas.drawPath(rightUpper, upperPagePaint);

    canvas.restore();
  }

  void _drawBookmarkRibbon(Canvas canvas, double bookmarkT, double alpha) {
    if (bookmarkT <= 0.01) return;
    final drop = bookmarkT.clamp(0.0, 1.15);

    canvas.save();
    canvas.translate(0, -9.0 * (1.0 - drop));

    final ribbonPath = Path()
      ..moveTo(53.5, 73.5)
      ..lineTo(60.5, 70.7)
      ..lineTo(60.5, 86.5)
      ..lineTo(57.0, 83.2)
      ..lineTo(53.5, 86.5)
      ..close();

    final ribbonPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.secondary.withValues(alpha: alpha), // #0D9488
          const Color(0xFF2DD4BF).withValues(alpha: alpha), // Bright Teal tip
        ],
      ).createShader(const Rect.fromLTWH(53, 70, 8, 18));

    canvas.drawPath(ribbonPath, ribbonPaint);
    canvas.restore();
  }

  void _drawMonogramLH(Canvas canvas, double wingSpread, double alpha) {
    final whitePaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(50, 52);
    canvas.scale(wingSpread, 1.0);
    canvas.translate(-50, -52);

    final pathL = Path()
      ..moveTo(23.0, 29.5)
      ..lineTo(31.5, 33.0)
      ..lineTo(31.5, 60.5)
      ..lineTo(47.5, 67.0)
      ..lineTo(47.5, 75.5)
      ..lineTo(23.0, 65.5)
      ..close();
    canvas.drawPath(pathL, whitePaint);

    final pathH = Path()
      ..moveTo(52.5, 39.5)
      ..lineTo(60.5, 36.2)
      ..lineTo(60.5, 50.2)
      ..lineTo(69.0, 46.8)
      ..lineTo(69.0, 32.8)
      ..lineTo(77.0, 29.5)
      ..lineTo(77.0, 65.5)
      ..lineTo(69.0, 68.8)
      ..lineTo(69.0, 54.8)
      ..lineTo(60.5, 58.2)
      ..lineTo(60.5, 72.2)
      ..lineTo(52.5, 75.5)
      ..close();
    canvas.drawPath(pathH, whitePaint);

    canvas.restore();
  }

  void _drawShimmerSweep(Canvas canvas, double t) {
    final sweepCenter = -60.0 + 220.0 * t;
    final rect = Rect.fromLTWH(sweepCenter - 32, -20, 64, 140);

    canvas.save();
    canvas.translate(50, 50);
    canvas.rotate(-math.pi / 5.5);
    canvas.translate(-50, -50);

    final shimmerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.24),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, shimmerPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LibraryHubConceptCPainter oldDelegate) {
    return oldDelegate.openProgress != openProgress ||
        oldDelegate.fanProgress != fanProgress ||
        oldDelegate.bookmarkProgress != bookmarkProgress ||
        oldDelegate.shimmerProgress != shimmerProgress;
  }
}
