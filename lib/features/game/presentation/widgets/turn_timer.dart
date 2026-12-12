import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../../core/audio/audio_manager.dart';
import '../../../../core/localization/app_localizations.dart';

typedef EffectPlayer = Future<void> Function(String sound, String eventId);

/// Countdown shown during a timed match. The host's deadline is authoritative:
/// this widget only displays it (corrected by [clockOffsetMs]) and plays the
/// warning sounds; it never decides when a turn ends.
class TurnTimer extends StatefulWidget {
  const TurnTimer({
    super.key,
    required this.deadlineEpochMs,
    required this.durationSeconds,
    required this.clockOffsetMs,
    required this.turnNumber,
    required this.matchId,
    required this.l10n,
    this.nowMs,
    this.playEffect,
    this.secondsListenable,
  });

  final int? deadlineEpochMs;
  final int durationSeconds;
  final int clockOffsetMs;
  final int turnNumber;
  final String matchId;
  final AppLocalizations l10n;

  /// Test seam for the wall clock (milliseconds since epoch).
  final int Function()? nowMs;

  /// Test seam for audio; defaults to the shared [AudioManager].
  final EffectPlayer? playEffect;

  /// Optional sink for the remaining whole seconds, so other widgets (the
  /// guide) can react without owning a second ticker. Updated outside the
  /// build phase.
  final ValueNotifier<int?>? secondsListenable;

  @override
  State<TurnTimer> createState() => _TurnTimerState();
}

class _TurnTimerState extends State<TurnTimer> {
  Timer? _ticker;
  int _remaining = 0;
  bool _warned10 = false;
  bool _warned5 = false;
  bool _expiredPlayed = false;

  @override
  void initState() {
    super.initState();
    _update();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _update(),
    );
  }

  @override
  void didUpdateWidget(covariant TurnTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId ||
        oldWidget.turnNumber != widget.turnNumber ||
        oldWidget.deadlineEpochMs != widget.deadlineEpochMs) {
      _warned10 = false;
      _warned5 = false;
      _expiredPlayed = false;
      _update();
    }
  }

  void _play(String sound, String id) {
    final custom = widget.playEffect;
    unawaited(
      custom != null
          ? custom(sound, id)
          : AudioManager.instance.playEffect(sound, eventId: id),
    );
  }

  void _update() {
    final deadline = widget.deadlineEpochMs;
    if (deadline == null) return;
    final wall = widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;
    final next = ((deadline - (wall + widget.clockOffsetMs)) / 1000)
        .ceil()
        .clamp(0, widget.durationSeconds)
        .toInt();
    final key = '${widget.matchId}-${widget.turnNumber}';
    if (next <= 10 && next > 5 && !_warned10) {
      _warned10 = true;
      _play('timer_warning', 'timer10-$key');
    }
    if (next <= 5 && next > 0 && !_warned5) {
      _warned5 = true;
      _play('timer_critical', 'timer5-$key');
    }
    if (next == 0 && !_expiredPlayed) {
      _expiredPlayed = true;
      _play('timer_expired', 'timer-expired-$key');
    }
    if (mounted && next != _remaining) setState(() => _remaining = next);
    _publish(next);
  }

  /// Deferred to a microtask: [_update] also runs from initState and
  /// didUpdateWidget, where notifying listeners would rebuild mid-build.
  void _publish(int seconds) {
    final sink = widget.secondsListenable;
    if (sink == null || sink.value == seconds) return;
    scheduleMicrotask(() {
      if (mounted) sink.value = seconds;
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = _remaining / widget.durationSeconds;
    final color = _remaining <= 5
        ? Colors.red
        : _remaining <= 10
        ? Colors.orange
        : scheme.primary;
    final minutes = (_remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remaining % 60).toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 5,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                Icon(Icons.timer_rounded, size: 21, color: color),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.l10n.t('time_left'),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: Text(
                    _remaining == 0
                        ? widget.l10n.t('time_expired')
                        : '$minutes:$seconds',
                    key: ValueKey(_remaining == 0 ? 'expired' : 'countdown'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
