import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';
import '../../../../core/localization/app_localizations.dart';

/// Shows whose turn it is and the current clue. The banner slides and fades
/// when the active team changes, so a turn change is noticed without sound.
class TurnBanner extends StatelessWidget {
  const TurnBanner({
    super.key,
    required this.currentTeam,
    required this.isMyTurn,
    required this.clueWord,
    required this.clueNumber,
    required this.guessesRemaining,
    required this.l10n,
  });

  final String currentTeam;
  final bool isMyTurn;
  final String? clueWord;
  final Object? clueNumber;
  final Object guessesRemaining;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final color = Dm.team(currentTeam);
    return AnimatedSwitcher(
      duration: DmSpace.medium,
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -0.25),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey('$currentTeam-$isMyTurn'),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: .38),
              color.withValues(alpha: .12),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: .7)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.flag_rounded, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isMyTurn ? l10n.t('your_turn') : l10n.t('opponent_turn'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (clueWord != null)
                  Text(
                    '${l10n.t('guesses_left')}: $guessesRemaining',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
              ],
            ),
            if (clueWord != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_rounded,
                      size: 20,
                      color: Dm.gold,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$clueWord · $clueNumber',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Dm.gold,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
