import 'package:flutter/material.dart';

/// Fade + rise entrance used to stagger content on screen load. Uses a
/// one-shot [TweenAnimationBuilder], so no controller needs disposing, and
/// shows the child immediately when the system asks to reduce motion.
class Entrance extends StatelessWidget {
  const Entrance({super.key, required this.child, this.delay = 0});

  final Widget child;

  /// Stagger step; each unit delays the animation by 70 ms.
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delay * 70),
      curve: Interval(
        (delay * 70) / (380 + delay * 70),
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 18),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
