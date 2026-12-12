import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/damascus_colors.dart';

/// Animated emblem of the built-in guide: a lantern-like orb with a slowly
/// turning eight-point star and a pulsing halo. Purely decorative and local.
class GuideEmblem extends StatefulWidget {
  const GuideEmblem({super.key, this.size = 46});

  final double size;

  @override
  State<GuideEmblem> createState() => _GuideEmblemState();
}

class _GuideEmblemState extends State<GuideEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _EmblemPainter(progress: _c.value)),
      ),
    ),
  );
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final pulse = 0.5 + 0.5 * math.sin(progress * 2 * math.pi);
    canvas.drawCircle(
      c,
      r * (0.92 + 0.08 * pulse),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Dm.gold.withValues(alpha: 0.35 + 0.2 * pulse),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r * 0.66,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFF2E8F86), Dm.deepTeal, Dm.navy],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.66)),
    );
    canvas.drawCircle(
      c,
      r * 0.66,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..color = Dm.gold,
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(progress * 2 * math.pi);
    final star = Path();
    for (var i = 0; i < 16; i++) {
      final rad = (i.isEven ? 0.46 : 0.22) * r;
      final a = -math.pi / 2 + i * math.pi / 8;
      final p = Offset(rad * math.cos(a), rad * math.sin(a));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = Dm.gold.withValues(alpha: 0.95));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter old) => old.progress != progress;
}
