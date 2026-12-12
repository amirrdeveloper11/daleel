import 'package:flutter/material.dart';

import 'damascus_colors.dart';
import 'damascus_patterns.dart';

/// Atmospheric background: gradient, quiet pattern, and a slowly drifting
/// lantern glow. The pattern is static and isolated in its own repaint
/// boundary; only the glow animates, and not at all when the system asks to
/// reduce motion.
class DamascusBackground extends StatefulWidget {
  const DamascusBackground({super.key, this.child, this.animated = true});

  final Widget? child;
  final bool animated;

  @override
  State<DamascusBackground> createState() => _DamascusBackgroundState();
}

class _DamascusBackgroundState extends State<DamascusBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animated && !reduce) {
      if (!_glow.isAnimating) _glow.repeat(reverse: true);
    } else {
      _glow.stop();
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final patternColor = dark
        ? Dm.gold.withValues(alpha: 0.055)
        : Dm.teal.withValues(alpha: 0.06);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: dark
                ? Dm.nightGradient
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Dm.ivory, Dm.pearl],
                  ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: DamascusPatternPainter(color: patternColor),
          ),
        ),
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _glow,
              builder: (context, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.7 + _glow.value * 1.4, -1.05),
                    radius: 1.15,
                    colors: [
                      (dark ? Dm.gold : Dm.goldDeep).withValues(
                        alpha: dark ? 0.13 : 0.10,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

/// Drop-in replacement for [Scaffold] that paints the Damascus background.
class DamascusScaffold extends StatelessWidget {
  const DamascusScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.extendBodyBehindAppBar = false,
    this.animatedBackground = true,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;
  final bool extendBodyBehindAppBar;
  final bool animatedBackground;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    extendBodyBehindAppBar: extendBodyBehindAppBar,
    resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    appBar: appBar,
    floatingActionButton: floatingActionButton,
    bottomNavigationBar: bottomNavigationBar,
    body: body,
  ).withBackground(animatedBackground);
}

extension on Widget {
  Widget withBackground(bool animated) => Builder(
    builder: (context) => Stack(
      fit: StackFit.expand,
      children: [
        DamascusBackground(animated: animated),
        this,
      ],
    ),
  );
}
