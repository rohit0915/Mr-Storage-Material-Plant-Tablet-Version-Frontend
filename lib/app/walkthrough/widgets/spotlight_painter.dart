import 'package:flutter/material.dart';

/// CustomPainter that renders:
/// 1. A semi-transparent dark overlay covering the entire screen.
/// 2. A crisp rounded-rectangular spotlight cutout for the target widget.
/// 3. A luminous white glowing border outlining the highlighted area (matching the reference UI).
class SpotlightPainter extends CustomPainter {
  const SpotlightPainter({
    required this.targetRect,
    required this.borderRadius,
    this.overlayColor = const Color(0xB8090D1A), // 72% opacity dark navy overlay
    this.borderColor = const Color(0xFFFFFFFF),
    this.borderWidth = 2.0,
    this.glowColor = const Color(0x66FFFFFF),
    this.glowWidth = 4.0,
  });

  final Rect? targetRect;
  final BorderRadius borderRadius;
  final Color overlayColor;
  final Color borderColor;
  final double borderWidth;
  final Color glowColor;
  final double glowWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final fullScreenRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final backgroundPath = Path()..addRect(fullScreenRect);

    if (targetRect == null || targetRect!.isEmpty) {
      // No target: render solid dark overlay
      canvas.drawRect(fullScreenRect, Paint()..color = overlayColor);
      return;
    }

    final spotlightRRect = RRect.fromRectAndCorners(
      targetRect!,
      topLeft: borderRadius.topLeft,
      topRight: borderRadius.topRight,
      bottomLeft: borderRadius.bottomLeft,
      bottomRight: borderRadius.bottomRight,
    );

    final spotlightPath = Path()..addRRect(spotlightRRect);

    // Difference between the full screen and the spotlight shape
    final cutoutPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      spotlightPath,
    );

    // 1. Draw dark background cutout
    final overlayPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(cutoutPath, overlayPaint);

    // 2. Draw soft luminous outer glow around spotlight
    if (glowWidth > 0 && glowColor.a > 0) {
      final glowPaint = Paint()
        ..color = glowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = glowWidth
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
      canvas.drawRRect(spotlightRRect, glowPaint);
    }

    // 3. Draw crisp high-contrast white stroke border matching reference screenshot
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawRRect(spotlightRRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.overlayColor != overlayColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.glowWidth != glowWidth;
  }
}
