import 'dart:math' as math;
import 'package:flutter/material.dart';

class FaceOverlayPainter extends CustomPainter {
  final Color ovalColor;
  final double progress;
  final double scanLine; // 0.0 – 1.0 position of scan line inside oval
  final bool faceDetected;
  final double pulseRadius; // extra glow radius

  const FaceOverlayPainter({
    this.ovalColor = Colors.white,
    this.progress = 0.0,
    this.scanLine = 0.0,
    this.faceDetected = false,
    this.pulseRadius = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height * 0.42;
    final ovalW = size.width * 0.82;
    final ovalH = size.height * 0.56;
    final ovalRect = Rect.fromCenter(
        center: Offset(centerX, centerY), width: ovalW, height: ovalH);

    // ── 1. Dimmed backdrop with oval cutout ──
    final dimPaint = Paint()..color = Colors.black.withOpacity(0.65);
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, dimPaint);

    // ── 2. Outer glow / pulse ring when face detected ──
    if (faceDetected && pulseRadius > 0) {
      final glowPaint = Paint()
        ..color = const Color(0xFF4ADE80).withOpacity(0.15 * (1 - pulseRadius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8 + pulseRadius * 20
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawOval(
        ovalRect.inflate(pulseRadius * 18),
        glowPaint,
      );
    }

    // ── 3. Main oval border ──
    final borderPaint = Paint()
      ..color = ovalColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = faceDetected ? 3.5 : 2.5
      ..maskFilter = faceDetected
          ? MaskFilter.blur(BlurStyle.normal, 4)
          : null;
    canvas.drawOval(ovalRect, borderPaint);

    // ── 4. Corner brackets (like biometric scanner) ──
    _drawCornerBrackets(canvas, ovalRect, ovalColor);

    // ── 5. Scanning line (only when no face detected or scanning) ──
    if (!faceDetected || progress == 0) {
      _drawScanLine(canvas, ovalRect, scanLine);
    }

    // ── 6. Progress arc ──
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = const Color(0xFF4ADE80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        ovalRect.deflate(-3),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }

    // ── 7. Center crosshair dots when face detected ──
    if (faceDetected) {
      _drawCrosshairDots(canvas, Offset(centerX, centerY), ovalColor);
    }
  }

  void _drawCornerBrackets(Canvas canvas, Rect oval, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const bracketLen = 22.0;
    final cx = oval.center.dx;
    final cy = oval.center.dy;
    final rx = oval.width / 2;
    final ry = oval.height / 2;

    // 8 corner points on the oval: top, bottom, left, right, and diagonals
    final angles = [
      -math.pi / 2,       // top
      math.pi / 2,        // bottom
      math.pi,            // left
      0.0,                // right
      -math.pi * 3 / 4,   // top-left
      -math.pi / 4,       // top-right
      math.pi * 3 / 4,    // bottom-left
      math.pi / 4,        // bottom-right
    ];

    for (final angle in angles) {
      final px = cx + rx * math.cos(angle);
      final py = cy + ry * math.sin(angle);
      final nx = math.cos(angle); // normal direction outward
      final ny = math.sin(angle);
      // tangent direction (perpendicular to normal)
      final tx = -math.sin(angle);
      final ty = math.cos(angle);

      final pt = Offset(px, py);
      canvas.drawLine(
        pt - Offset(tx, ty) * bracketLen / 2,
        pt + Offset(tx, ty) * bracketLen / 2,
        paint,
      );
      // Small outward tick
      canvas.drawLine(
        pt,
        pt + Offset(nx, ny) * 8,
        paint..strokeWidth = 2,
      );
      paint.strokeWidth = 3.5;
    }
  }

  void _drawScanLine(Canvas canvas, Rect oval, double t) {
    // t goes 0→1, maps to top→bottom of oval
    final top = oval.top;
    final bottom = oval.bottom;
    final cy = top + (bottom - top) * t;

    // Clip to oval using a path
    final clipPath = Path()..addOval(oval);
    canvas.save();
    canvas.clipPath(clipPath);

    // Gradient scan line
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          const Color(0xFF1A73E8).withOpacity(0.0),
          const Color(0xFF1A73E8).withOpacity(0.8),
          const Color(0xFF4ADE80).withOpacity(0.9),
          const Color(0xFF1A73E8).withOpacity(0.8),
          const Color(0xFF1A73E8).withOpacity(0.0),
          Colors.transparent,
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTRB(oval.left, cy - 1, oval.right, cy + 1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawLine(
      Offset(oval.left, cy),
      Offset(oval.right, cy),
      scanPaint,
    );

    // Glow below scan line
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1A73E8).withOpacity(0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTRB(oval.left, cy, oval.right, cy + 60))
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(oval.left, cy, oval.right, cy + 60),
      glowPaint,
    );

    canvas.restore();
  }

  void _drawCrosshairDots(Canvas canvas, Offset center, Color color) {
    final dotPaint = Paint()..color = color.withOpacity(0.6);
    const offsets = [
      Offset(-30, 0), Offset(30, 0),
      Offset(0, -30), Offset(0, 30),
    ];
    for (final o in offsets) {
      canvas.drawCircle(center + o, 2.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) =>
      oldDelegate.ovalColor != ovalColor ||
      oldDelegate.progress != progress ||
      oldDelegate.scanLine != scanLine ||
      oldDelegate.faceDetected != faceDetected ||
      oldDelegate.pulseRadius != pulseRadius;
}
