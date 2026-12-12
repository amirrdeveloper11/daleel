import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';
import '../../../../core/localization/app_localizations.dart';

/// Team HUD pill. The active team glows; the number animates on change.
class TeamScore extends StatelessWidget {
  const TeamScore({
    super.key,
    required this.team,
    required this.score,
    required this.active,
    required this.l10n,
  });

  final String team;
  final Object score;
  final bool active;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final red = team == 'red';
    final color = Dm.team(team);
    return AnimatedContainer(
      duration: DmSpace.medium,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: active ? .42 : .12),
            color.withValues(alpha: active ? .18 : .06),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: active ? .9 : .25),
          width: active ? 1.6 : 1,
        ),
        boxShadow: active
            ? [BoxShadow(color: color.withValues(alpha: .4), blurRadius: 16)]
            : null,
      ),
      child: Row(
        children: [
          Icon(
            red ? Icons.diamond_rounded : Icons.circle,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              red ? l10n.t('red_team') : l10n.t('blue_team'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AnimatedSwitcher(
            duration: DmSpace.medium,
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: anim,
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Text(
              '$score',
              key: ValueKey('$score'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}
