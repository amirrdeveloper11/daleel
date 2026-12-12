import 'package:flutter/material.dart';

import '../../../core/design/damascus_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../domain/guide_tip_engine.dart';
import 'guide_emblem.dart';

/// Contextual hint card from the built-in guide ("رفيق دليل").
///
/// The text is chosen by [GuideTipEngine] from public information only. The
/// small caption states that this is a local rule-based helper.
class GuideBubble extends StatelessWidget {
  const GuideBubble({super.key, required this.context_, this.compact = false});

  final GuideContext context_;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final key = GuideTipEngine.tipKey(context_);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      label: '${l10n.t('guide_name')}: ${l10n.t(key)}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
        decoration: BoxDecoration(
          color: (dark ? Dm.deepTeal : Colors.white).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Dm.gold.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            GuideEmblem(size: compact ? 36 : 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.t('guide_name'),
                    style: const TextStyle(
                      color: Dm.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: DmSpace.medium,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.2),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      l10n.t(key),
                      key: ValueKey(key),
                      style: TextStyle(
                        fontSize: compact ? 12.5 : 13.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
