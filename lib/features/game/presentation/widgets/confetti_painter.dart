import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';

/// Deterministic falling confetti (no random state, so repaints are cheap and
/// identical across devices). [progress] runs 0..1 repeatedly.
class ConfettiPainter extends CustomPainter {
  const ConfettiPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  static const int _count = 36;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _count; i++) {
      final seed = (i * 7919) % 997 / 997.0;
      final speed = 0.6 + (i % 5) * 0.12;
      final t = (progress * speed + seed) % 1.0;
      final x =
          ((i * 53) % 100) / 100 * size.width +
          math.sin(t * math.pi * 4 + i) * 12;
      final y = t * (size.height + 40) - 20;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.85);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * math.pi * 6 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 11),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter old) => old.progress != progress;

  static const List<Color> festive = [
    Dm.gold,
    Dm.emerald,
    Dm.copper,
    Colors.white,
  ];
}
