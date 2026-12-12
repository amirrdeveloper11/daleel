import 'package:flutter/material.dart';

import 'damascus_colors.dart';
import 'damascus_patterns.dart';

/// Premium surface: translucent plate with a brass frame. Use sparingly for
/// the main content block of a screen, not around every row.
class DamascusPanel extends StatelessWidget {
  const DamascusPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DmSpace.lg),
    this.tint,
    this.ornaments = true,
    this.radius = DmSpace.radiusMd,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final bool ornaments;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = tint ?? (dark ? Dm.midnight : Colors.white);
    return CustomPaint(
      foregroundPainter: BrassFramePainter(
        color: (dark ? Dm.gold : Dm.goldDeep).withValues(alpha: 0.55),
        radius: radius,
        ornaments: ornaments,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: base.withValues(alpha: dark ? 0.82 : 0.9),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// Section title with a small brass ornament, used above grouped content.
class DamascusHeading extends StatelessWidget {
  const DamascusHeading(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? Dm.gold : Dm.goldDeep;
    return Padding(
      padding: const EdgeInsets.only(bottom: DmSpace.md),
      child: Row(
        children: [
          Icon(icon ?? Icons.diamond_outlined, size: 14, color: accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFamily: 'ReemKufi',
                color: accent,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(height: 1, color: accent.withValues(alpha: 0.3)),
          ),
        ],
      ),
    );
  }
}
