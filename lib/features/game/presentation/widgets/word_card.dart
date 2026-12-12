import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_patterns.dart';
import '../../../../core/design/haptics.dart';

/// Board card with a 3-D flip when it becomes revealed.
///
/// [color] is only non-null when the viewer may know it (spymaster key or an
/// already revealed card); the widget never infers hidden information.
/// Every revealed colour also carries a shape mark, so colour is never the
/// only signal.
class WordCard extends StatefulWidget {
  const WordCard({
    super.key,
    required this.word,
    required this.color,
    required this.revealed,
    required this.spymaster,
    required this.onTap,
  });

  final String word;
  final String? color;
  final bool revealed;
  final bool spymaster;
  final VoidCallback? onTap;

  @override
  State<WordCard> createState() => _WordCardState();
}

class _WordCardState extends State<WordCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
    value: widget.revealed ? 1 : 0,
  );
  late final Animation<double> _flip = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  @override
  void didUpdateWidget(covariant WordCard old) {
    super.didUpdateWidget(old);
    if (widget.revealed == old.revealed) return;
    if (widget.revealed) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
      Haptics.medium();
    } else {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _tap() {
    Haptics.selection();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final front = _Face.front(
      word: widget.word,
      color: widget.spymaster ? widget.color : null,
      dark: dark,
      tappable: widget.onTap != null,
    );
    final back = _Face.back(word: widget.word, color: widget.color);
    return Semantics(
      button: widget.onTap != null,
      label: widget.word,
      child: GestureDetector(
        onTap: widget.onTap == null ? null : _tap,
        child: AnimatedBuilder(
          animation: _flip,
          builder: (context, _) {
            final v = _flip.value;
            final showBack = v >= 0.5;
            final angle = v * math.pi;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(showBack ? angle - math.pi : angle),
              child: showBack ? back : front,
            );
          },
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face.front({
    required this.word,
    required this.color,
    required this.dark,
    required this.tappable,
  }) : revealed = false;

  const _Face.back({required this.word, required this.color})
    : revealed = true,
      dark = true,
      tappable = false;

  final String word;
  final String? color;
  final bool revealed;
  final bool dark;
  final bool tappable;

  static Color _base(String? c) => switch (c) {
    'red' => Dm.teamRed,
    'blue' => Dm.teamBlue,
    'assassin' => Dm.assassin,
    _ => Dm.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    if (revealed) {
      final base = _base(color);
      final light = color == 'neutral' || color == null;
      final fg = light ? const Color(0xFF3A3123) : Colors.white;
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              base.withValues(alpha: 1),
              Color.lerp(base, Colors.black, .28)!,
            ],
          ),
          border: Border.all(
            color: color == 'assassin' ? Dm.gold : Colors.white24,
            width: color == 'assassin' ? 1.6 : 0.8,
          ),
          boxShadow: [
            BoxShadow(color: base.withValues(alpha: .45), blurRadius: 10),
          ],
        ),
        child: _content(fg, color ?? 'neutral'),
      );
    }
    final tint = color == null ? null : _base(color);
    final plate = dark ? Dm.midnight : Colors.white;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: tint == null
            ? plate
            : Color.alphaBlend(tint.withValues(alpha: .28), plate),
        border: Border.all(
          color: (tint ?? (dark ? Dm.gold : Dm.goldDeep)).withValues(
            alpha: tint == null ? (tappable ? .6 : .3) : .9,
          ),
          width: tint == null ? 1 : 1.4,
        ),
        boxShadow: tappable
            ? [BoxShadow(color: Dm.gold.withValues(alpha: .18), blurRadius: 8)]
            : null,
      ),
      child: _content(
        dark ? const Color(0xFFF1EBDD) : Dm.ink,
        tint == null ? null : color,
      ),
    );
  }

  Widget _content(Color fg, String? markKind) => Stack(
    alignment: Alignment.center,
    children: [
      if (!revealed && color == null)
        const Positioned.fill(
          child: Opacity(
            opacity: 0.5,
            child: CustomPaint(
              painter: DamascusPatternPainter(
                color: Color(0x14D9B36C),
                cell: 30,
              ),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(3, 8, 3, 3),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            word,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: fg,
            ),
          ),
        ),
      ),
      if (markKind != null)
        PositionedDirectional(
          top: 4,
          start: 4,
          child: SizedBox(
            width: 9,
            height: 9,
            child: CustomPaint(
              painter: TeamMarkPainter(
                kind: markKind,
                color: fg.withValues(alpha: .85),
              ),
            ),
          ),
        ),
    ],
  );
}
