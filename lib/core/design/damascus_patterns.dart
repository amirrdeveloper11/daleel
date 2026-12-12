import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Tiled eight-pointed-star lattice (khatam) with a small rosette centre: a
/// motif found in Damascene woodwork and mother-of-pearl inlay. Drawn with
/// strokes only, so it stays a quiet texture behind content.
class DamascusPatternPainter extends CustomPainter {
  const DamascusPatternPainter({required this.color, this.cell = 64});

  final Color color;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = cell * 0.36;
    final star = _star(r);
    final rosette = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: r * 0.28));
    final link = Path()
      ..moveTo(cell / 2 - r * 0.32, 0)
      ..lineTo(cell / 2, r * 0.18)
      ..lineTo(cell / 2 + r * 0.32, 0)
      ..lineTo(cell / 2, -r * 0.18)
      ..close();

    var row = 0;
    for (var y = 0.0; y < size.height + cell; y += cell / 2, row++) {
      final offsetX = row.isOdd ? cell / 2 : 0.0;
      for (var x = -cell + offsetX; x < size.width + cell; x += cell) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPath(star, paint);
        canvas.drawPath(rosette, paint);
        canvas.drawPath(link, paint);
        canvas.restore();
      }
    }
  }

  static Path _star(double radius) {
    final path = Path();
    const points = 8;
    for (var i = 0; i < points * 2; i++) {
      final isOuter = i.isEven;
      final rad = isOuter ? radius : radius * 0.62;
      final angle = -math.pi / 2 + i * math.pi / points;
      final p = Offset(rad * math.cos(angle), rad * math.sin(angle));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant DamascusPatternPainter old) =>
      old.color != color || old.cell != cell;
}

/// Brass frame: outer stroke, inner hairline and four corner diamonds.
class BrassFramePainter extends CustomPainter {
  const BrassFramePainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1.4,
    this.ornaments = true,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final bool ornaments;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(strokeWidth / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRRect(outer, paint);
    canvas.drawRRect(
      outer.deflate(4),
      paint
        ..strokeWidth = 0.6
        ..color = color.withValues(alpha: color.a * 0.55),
    );
    if (!ornaments) return;
    final fill = Paint()..color = color;
    for (final c in [
      Offset(radius * .55, 0),
      Offset(size.width - radius * .55, 0),
      Offset(radius * .55, size.height),
      Offset(size.width - radius * .55, size.height),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - 3.6)
          ..lineTo(c.dx + 3.6, c.dy)
          ..lineTo(c.dx, c.dy + 3.6)
          ..lineTo(c.dx - 3.6, c.dy)
          ..close(),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BrassFramePainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.ornaments != ornaments;
}

/// Small team marks drawn on revealed cards so colour is never the only cue.
class TeamMarkPainter extends CustomPainter {
  const TeamMarkPainter({required this.kind, required this.color});

  /// 'red' (diamond), 'blue' (circle), 'neutral' (dash), 'assassin' (cross).
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.28
      ..strokeCap = StrokeCap.round;
    switch (kind) {
      case 'red':
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r, c.dy)
            ..close(),
          fill,
        );
      case 'blue':
        canvas.drawCircle(c, r, fill);
      case 'assassin':
        canvas.drawLine(c + Offset(-r, -r) * .8, c + Offset(r, r) * .8, stroke);
        canvas.drawLine(c + Offset(r, -r) * .8, c + Offset(-r, r) * .8, stroke);
      default:
        canvas.drawLine(c + Offset(-r, 0) * .9, c + Offset(r, 0) * .9, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant TeamMarkPainter old) =>
      old.kind != kind || old.color != color;
}
