import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/entrance.dart';
import '../../../../core/design/game_buttons.dart';
import '../../../../core/design/haptics.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../rooms/presentation/providers/room_provider.dart';
import '../providers/game_provider.dart';
import '../widgets/confetti_painter.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.status});

  final String status;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  bool get _won => widget.status == 'redWon' || widget.status == 'blueWon';

  @override
  void initState() {
    super.initState();
    Haptics.heavy();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_won && !reduce) {
      if (!_loop.isAnimating) _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<RoomProvider>();
    final snapshot = context.watch<GameProvider>().snapshot;
    final winner = snapshot?['winner']?.toString() ?? 'red';
    final accent = _won ? Dm.gold : Dm.team(winner);
    final title = switch (widget.status) {
      'redWon' => l10n.t('red_wins'),
      'blueWon' => l10n.t('blue_wins'),
      'redLost' => l10n.t('red_lost'),
      _ => l10n.t('blue_lost'),
    };
    final stats = _Stats.from(snapshot);
    return DamascusScaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_won)
            IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (context, _) => CustomPaint(
                    painter: ConfettiPainter(
                      progress: _loop.value,
                      colors: ConfettiPainter.festive,
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.elasticOut,
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 156,
                      height: 156,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [accent.withValues(alpha: .45), Dm.midnight],
                        ),
                        border: Border.all(color: accent, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .5),
                            blurRadius: 40,
                          ),
                        ],
                      ),
                      child: Icon(
                        _won
                            ? Icons.emoji_events_rounded
                            : Icons.dangerous_rounded,
                        size: 84,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Entrance(
                    delay: 2,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(color: accent),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Entrance(
                    delay: 3,
                    child: Text(
                      _won ? l10n.t('result') : l10n.t('assassin'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (stats != null)
                    Entrance(
                      delay: 4,
                      child: DamascusPanel(
                        child: Column(
                          children: [
                            DamascusHeading(
                              l10n.t('result_stats'),
                              icon: Icons.insights_rounded,
                            ),
                            Row(
                              children: [
                                _StatTile(
                                  label: l10n.t('stat_turns'),
                                  value: '${stats.turns}',
                                ),
                                _StatTile(
                                  label: l10n.t('stat_red_found'),
                                  value: '${stats.red}',
                                  color: Dm.teamRed,
                                ),
                                _StatTile(
                                  label: l10n.t('stat_blue_found'),
                                  value: '${stats.blue}',
                                  color: Dm.teamBlue,
                                ),
                                _StatTile(
                                  label: l10n.t('stat_revealed'),
                                  value: '${stats.revealed}',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 26),
                  if (provider.isHost) ...[
                    GoldButton(
                      icon: Icons.refresh_rounded,
                      label: l10n.t('replay'),
                      onPressed: () => provider.sendAction('replay'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  GhostButton(
                    icon: Icons.home_rounded,
                    label: l10n.t('back_home'),
                    onPressed: () async {
                      await context.read<RoomProvider>().leaveRoom();
                      if (context.mounted) {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Match summary derived only from the snapshot's public (post-game) data.
/// Per-player contribution is not tracked by the engine, so none is shown.
class _Stats {
  const _Stats(this.turns, this.red, this.blue, this.revealed);

  final int turns;
  final int red;
  final int blue;
  final int revealed;

  static _Stats? from(Map<String, dynamic>? game) {
    if (game == null) return null;
    final cards = (game['cards'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .where((c) => c['revealed'] == true)
        .toList();
    int count(String color) => cards.where((c) => c['color'] == color).length;
    return _Stats(
      (game['turnNumber'] as num?)?.toInt() ?? 0,
      count('red'),
      count('blue'),
      cards.length,
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: color ?? Dm.gold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    ),
  );
}
