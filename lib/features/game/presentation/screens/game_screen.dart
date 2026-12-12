import 'dart:async';
import '../../../../core/audio/audio_manager.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../features/history/domain/match_record.dart';
import '../../../../features/history/presentation/history_provider.dart';
import '../../../rooms/presentation/providers/room_provider.dart';
import '../providers/game_provider.dart';
import '../widgets/team_score.dart';
import '../widgets/word_card.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../guide/domain/guide_tip_engine.dart';
import '../../../guide/presentation/guide_bubble.dart';
import '../widgets/turn_banner.dart';
import '../widgets/turn_timer.dart';
import 'scoreboard_screen.dart';
import 'result_screen.dart';
import '../../../rooms/presentation/screens/room_lobby_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  String? _savedStatus;
  String? _musicScene;
  final ValueNotifier<int?> _secondsLeft = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _secondsLeft.dispose();
    super.dispose();
  }

  /// Starts a music scene once per change instead of on every rebuild.
  void _ensureMusic(String scene) {
    if (_musicScene == scene) return;
    _musicScene = scene;
    unawaited(AudioManager.instance.playMusic(scene));
  }

  String? _lastPlayedEvent;

  @override
  Widget build(BuildContext context) => Consumer<RoomProvider>(
    builder: (context, roomProvider, _) {
      final l10n = AppLocalizations.of(context);
      final game = context.watch<GameProvider>().snapshot;
      final room = roomProvider.room;
      if (room == null) {
        final terminalError = roomProvider.error;
        final isTerminal =
            terminalError == 'host_left' ||
            terminalError == 'host_timeout' ||
            terminalError == 'room_unavailable' ||
            terminalError == 'removed' ||
            terminalError == 'session_expired';
        return DamascusScaffold(
          appBar: AppBar(),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: isTerminal
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.meeting_room_outlined, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          l10n.t(terminalError!),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () async {
                            await roomProvider.leaveRoom();
                            if (context.mounted) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            }
                          },
                          child: Text(l10n.t('back_home')),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      }
      if (game == null) {
        return DamascusScaffold(
          appBar: AppBar(title: Text(l10n.t('players'))),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const RoomLobbyScreen()),
                ),
                child: Text(l10n.t('players')),
              ),
            ),
          ),
        );
      }
      final status = game['status']?.toString() ?? 'playing';
      if (status == 'playing') {
        _savedStatus = null;
        _ensureMusic('gameplay');
        _playGameEvent(game);
      }
      if (status != 'playing') {
        final winner = game['winner']?.toString();
        final myPlayer =
            (game['players'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .where((p) => p['id'] == roomProvider.playerId)
                .firstOrNull;
        final didWin = winner != null && winner == myPlayer?['team'];
        _ensureMusic(didWin ? 'victory' : 'defeat');
        if (game['lastAction'] == 'assassin_selected') {
          unawaited(
            AudioManager.instance.playEffect(
              'assassin_reveal',
              eventId: 'assassin-${game['turnNumber']}',
            ),
          );
        }
        unawaited(
          AudioManager.instance.playEffect(
            didWin ? 'victory' : 'defeat',
            eventId:
                'result-${game['matchStartedAtEpochMs']}-${game['turnNumber']}-$status',
          ),
        );
        _saveCompletedMatch(game, room, status);
        return ResultScreen(status: status);
      }
      final players = (game['players'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList();
      final me = players
          .where((p) => p['id'] == roomProvider.playerId)
          .firstOrNull;
      final currentTeam = game['currentTeam']?.toString() ?? 'red';
      final timerDuration = (game['turnDurationSeconds'] as num?)?.toInt() ?? 0;
      final myTeam = me?['team']?.toString();
      final myRole = me?['role']?.toString();
      final isMyTurn = myTeam == currentTeam;
      final isSpymaster = myRole == 'spymaster';
      final clue = game['clue'] is Map<String, dynamic>
          ? game['clue'] as Map<String, dynamic>
          : null;
      final cards = (game['cards'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList();
      final score = game['score'] is Map<String, dynamic>
          ? game['score'] as Map<String, dynamic>
          : const <String, dynamic>{};
      return DamascusScaffold(
        appBar: AppBar(
          title: Text(l10n.t('board')),
          actions: [
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ScoreboardScreen()),
              ),
              icon: const Icon(Icons.leaderboard_rounded),
              tooltip: l10n.t('score'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (roomProvider.hostDisconnected)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(l10n.t('host_disconnected')),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TeamScore(
                        team: 'red',
                        score: score['red'] ?? 0,
                        active: currentTeam == 'red',
                        l10n: l10n,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TeamScore(
                        team: 'blue',
                        score: score['blue'] ?? 0,
                        active: currentTeam == 'blue',
                        l10n: l10n,
                      ),
                    ),
                  ],
                ),
              ),
              if (timerDuration > 0)
                TurnTimer(
                  deadlineEpochMs: (game['turnDeadlineEpochMs'] as num?)
                      ?.toInt(),
                  durationSeconds: timerDuration,
                  clockOffsetMs: (game['clockOffsetMs'] as num?)?.toInt() ?? 0,
                  turnNumber: (game['turnNumber'] as num?)?.toInt() ?? 0,
                  matchId: game['matchStartedAtEpochMs']?.toString() ?? 'match',
                  l10n: l10n,
                  secondsListenable: _secondsLeft,
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: Text(
                    l10n.t('no_timer'),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              TurnBanner(
                currentTeam: currentTeam,
                isMyTurn: isMyTurn,
                clueWord: clue?['word']?.toString(),
                clueNumber: clue?['number'],
                guessesRemaining: game['guessesRemaining'] ?? 0,
                l10n: l10n,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ValueListenableBuilder<int?>(
                  valueListenable: _secondsLeft,
                  builder: (context, seconds, _) => GuideBubble(
                    compact: true,
                    context_: GuideContext(
                      inGame: true,
                      isSpymaster: isSpymaster,
                      isMyTurn: isMyTurn,
                      clueGiven: clue != null,
                      timerEnabled: timerDuration > 0,
                      secondsLeft: seconds,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: GridView.builder(
                    itemCount: cards.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                          childAspectRatio: .78,
                        ),
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      return WordCard(
                        word: card['word']?.toString() ?? '',
                        color: card['color']?.toString(),
                        revealed: card['revealed'] == true,
                        spymaster: isSpymaster,
                        onTap:
                            !isSpymaster &&
                                isMyTurn &&
                                myRole == 'operative' &&
                                clue != null &&
                                card['revealed'] != true
                            ? () => _guess(
                                roomProvider,
                                card['id']?.toString() ?? '',
                              )
                            : null,
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _actionBar(
                  context,
                  roomProvider,
                  isMyTurn,
                  isSpymaster,
                  clue,
                  l10n,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  void _playGameEvent(Map<String, dynamic> game) {
    final action = game['lastAction']?.toString();
    final turn = (game['turnNumber'] as num?)?.toInt() ?? 0;
    if (action == null) return;
    final matchId = game['matchStartedAtEpochMs']?.toString() ?? 'match';
    final eventId =
        '$matchId:$turn:$action:${game['lastSelectedCardId'] ?? ''}';
    if (_lastPlayedEvent == eventId) return;
    _lastPlayedEvent = eventId;
    final revealed = game['lastRevealColor']?.toString();
    if (revealed != null) {
      final guessTeam = game['lastGuessTeam']?.toString();
      final reveal = switch (revealed) {
        'assassin' => 'assassin_reveal',
        'neutral' => 'neutral_reveal',
        _ => revealed == guessTeam ? 'friendly_reveal' : 'opponent_reveal',
      };
      unawaited(
        AudioManager.instance.playEffect(
          reveal,
          eventId: 'reveal-$matchId-${game['lastSelectedCardId']}',
        ),
      );
    }
    final sound = switch (action) {
      'game_started' => 'game_start',
      'clue_submitted' => 'clue_submitted',
      'turn_timeout' => 'timer_expired',
      'turn_ended' => 'turn_change',
      _ => null,
    };
    if (sound != null) {
      // Same id as the local countdown uses, so one expiry plays one sound.
      unawaited(
        AudioManager.instance.playEffect(
          sound,
          eventId: action == 'turn_timeout'
              ? 'timer-expired-$matchId-${turn - 1}'
              : eventId,
        ),
      );
    }
    if (action == 'turn_ended' || action == 'turn_timeout') {
      unawaited(
        AudioManager.instance.playEffect(
          'turn_start',
          eventId: 'turn-start-$matchId-$turn',
        ),
      );
    }
  }

  Widget _actionBar(
    BuildContext context,
    RoomProvider provider,
    bool isMyTurn,
    bool isSpymaster,
    Map<String, dynamic>? clue,
    AppLocalizations l10n,
  ) {
    if (!isMyTurn)
      return Text(
        l10n.t('waiting_host'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      );
    if (isSpymaster && clue == null) {
      return FilledButton.icon(
        onPressed: () => _showClueDialog(context, provider),
        icon: const Icon(Icons.lightbulb_rounded),
        label: Text(l10n.t('give_clue')),
      );
    }
    if (!isSpymaster && clue != null) {
      return OutlinedButton.icon(
        onPressed: () => provider.sendAction('end_turn'),
        icon: const Icon(Icons.stop_circle_outlined),
        label: Text(l10n.t('end_turn')),
      );
    }
    if (isSpymaster && clue != null)
      return Text(l10n.t('waiting_clue'), textAlign: TextAlign.center);
    return Text(l10n.t('waiting_clue'), textAlign: TextAlign.center);
  }

  Future<void> _showClueDialog(
    BuildContext context,
    RoomProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    var number = 1;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.t('give_clue')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 28,
                decoration: InputDecoration(labelText: l10n.t('clue_word')),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: number,
                decoration: InputDecoration(labelText: l10n.t('clue_number')),
                items: List.generate(
                  9,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1}'),
                  ),
                ),
                onChanged: (value) => setDialogState(() => number = value ?? 1),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                provider.sendAction('submit_clue', {
                  'clue': controller.text.trim(),
                  'number': number,
                });
                Navigator.pop(dialogContext);
              },
              child: Text(l10n.t('submit')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  void _guess(RoomProvider provider, String id) {
    unawaited(AudioManager.instance.playEffect('card_select'));
    try {
      provider.sendAction('guess_card', {'cardId': id});
    } catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _saveCompletedMatch(
    Map<String, dynamic> game,
    Map<String, dynamic> room,
    String status,
  ) {
    if (_savedStatus == status) return;
    _savedStatus = status;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final winner =
          game['winner']?.toString() ??
          (status.startsWith('red') ? 'red' : 'blue');
      final record = MatchRecord(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        date: DateTime.now(),
        language: room['language']?.toString() ?? 'en',
        players:
            (game['players'] as List<dynamic>? ?? const <dynamic>[]).length,
        winner: winner,
        turns: (game['turnNumber'] as num?)?.toInt() ?? 0,
      );
      unawaited(context.read<HistoryProvider>().add(record));
    });
  }
}
