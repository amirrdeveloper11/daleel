import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/daleel_theme.dart';
import '../providers/game_provider.dart';
import '../../../../core/design/damascus_background.dart';

class ScoreboardScreen extends StatelessWidget {
  const ScoreboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final game = context.watch<GameProvider>().snapshot;
    final players = (game?['players'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
    final score = game?['score'] is Map<String, dynamic>
        ? game!['score'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return DamascusScaffold(
      appBar: AppBar(title: Text(l10n.t('score'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: _ScoreCard(
                  title: l10n.t('red_team'),
                  score: score['red'] ?? 0,
                  color: DaleelPalette.pomegranate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ScoreCard(
                  title: l10n.t('blue_team'),
                  score: score['blue'] ?? 0,
                  color: DaleelPalette.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Text(
            l10n.t('players'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...players.map(
            (p) => ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: Theme.of(context).cardTheme.color,
              leading: Icon(
                p['role'] == 'spymaster'
                    ? Icons.visibility_rounded
                    : Icons.person_rounded,
              ),
              title: Text(p['nickname']?.toString() ?? ''),
              subtitle: Text(
                '${p['team'] == 'red'
                    ? l10n.t('red_team')
                    : p['team'] == 'blue'
                    ? l10n.t('blue_team')
                    : '—'} · ${p['role'] == 'spymaster'
                    ? l10n.t('spymaster')
                    : p['role'] == 'operative'
                    ? l10n.t('operative')
                    : '—'}',
              ),
              trailing: Icon(
                p['connected'] == true
                    ? Icons.wifi_rounded
                    : Icons.wifi_off_rounded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.title,
    required this.score,
    required this.color,
  });
  final String title;
  final Object score;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          '$score',
          style: TextStyle(
            color: color,
            fontSize: 34,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}
