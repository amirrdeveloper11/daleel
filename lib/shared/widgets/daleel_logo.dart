import 'package:flutter/material.dart';
import '../../core/theme/daleel_theme.dart';

class DaleelLogo extends StatelessWidget {
  const DaleelLogo({super.key, this.size = 68, this.showWordmark = false});
  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(size * .45),
              topRight: Radius.circular(size * .45),
              bottomLeft: Radius.circular(size * .18),
              bottomRight: Radius.circular(size * .18),
            ),
            border: Border.all(color: DaleelPalette.gold, width: 1.6),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: size * .12,
                child: Icon(
                  Icons.architecture_rounded,
                  size: size * .62,
                  color: DaleelPalette.ivory,
                ),
              ),
              Positioned(
                bottom: size * .12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _tile(DaleelPalette.pomegranate),
                    const SizedBox(width: 3),
                    _tile(DaleelPalette.gold),
                    const SizedBox(width: 3),
                    _tile(DaleelPalette.olive),
                  ],
                ),
              ),
              Positioned(
                top: size * .08,
                right: size * .13,
                child: Icon(
                  Icons.local_florist_rounded,
                  size: size * .19,
                  color: DaleelPalette.gold,
                ),
              ),
            ],
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'دليل',
                style: TextStyle(
                  fontSize: size * .33,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: color,
                ),
              ),
              Text(
                'DALEEL',
                style: TextStyle(
                  fontSize: size * .16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  color: DaleelPalette.gold,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _tile(Color color) => Container(
    width: size * .13,
    height: size * .18,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
      border: Border.all(
        color: DaleelPalette.ivory.withValues(alpha: .75),
        width: .5,
      ),
    ),
  );
}
