import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/audio/audio_manager.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/daleel_theme.dart';
import '../../../game/domain/enums/game_enums.dart';
import '../../../game/presentation/screens/game_screen.dart';
import '../../../game/presentation/providers/game_provider.dart';
import '../providers/room_provider.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/game_buttons.dart';
import '../../../guide/domain/guide_lobby_adapter.dart';
import '../../../guide/presentation/guide_bubble.dart';
import '../widgets/lobby_player_tile.dart';
import 'qr_invitation_screen.dart';

class RoomLobbyScreen extends StatefulWidget {
  const RoomLobbyScreen({super.key});

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  @override
  void initState() {
    super.initState();
    // Once on entry, not on every rebuild.
    unawaited(AudioManager.instance.playMusic('lobby'));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RoomProvider>(
      builder: (context, roomProvider, _) {
        final l10n = AppLocalizations.of(context);
        final room = roomProvider.room;
        final gameProvider = context.watch<GameProvider>();
        final players = room?['players'] is List<dynamic>
            ? (room!['players'] as List<dynamic>)
                  .whereType<Map<String, dynamic>>()
                  .toList()
            : <Map<String, dynamic>>[];
        final me = players
            .where((p) => p['id'] == roomProvider.playerId)
            .firstOrNull;
        final invitation = roomProvider.invitation;
        if (gameProvider.snapshot != null) {
          return DamascusScaffold(
            appBar: AppBar(title: Text(l10n.t('board'))),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sports_esports_rounded,
                      size: 72,
                      color: DaleelPalette.gold,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.t('board'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const GameScreen()),
                      ),
                      child: Text(l10n.t('select_card')),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (room == null) {
          final terminalError = roomProvider.error;
          final isTerminal =
              terminalError == 'host_left' ||
              terminalError == 'host_timeout' ||
              terminalError == 'room_unavailable' ||
              terminalError == 'removed' ||
              terminalError == 'session_expired';
          return DamascusScaffold(
            appBar: AppBar(title: Text(l10n.t('players'))),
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
                            style: Theme.of(context).textTheme.titleMedium,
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
        final team = TeamX.fromWire(me?['team']);
        final role = PlayerRoleX.fromWire(me?['role']);
        final locked = room['locked'] == true;
        final canStart = _canStart(players);
        return DamascusScaffold(
          appBar: AppBar(
            title: Text(l10n.t('players')),
            actions: [
              IconButton(
                onPressed: () => _leave(context, roomProvider),
                icon: const Icon(Icons.exit_to_app_rounded),
                tooltip: l10n.t('leave_room'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            children: [
              if (roomProvider.lastPlayerDeparture != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${roomProvider.lastPlayerDeparture} ${l10n.t('player_left_notice')}',
                  ),
                ),
              ],
              if (roomProvider.hostDisconnected) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l10n.t('host_disconnected'))),
                    ],
                  ),
                ),
              ],
              DamascusPanel(
                tint: Dm.deepTeal,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('room_code'),
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room['roomCode']?.toString() ?? '------',
                            style: const TextStyle(
                              color: Dm.gold,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 6,
                            ),
                          ),
                        ),
                        if (invitation != null)
                          IconButton.filledTonal(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const QrInvitationScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.qr_code_2_rounded),
                            tooltip: l10n.t('invitation'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${players.length}/8 ${l10n.t('players')}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GuideBubble(
                context_: GuideLobbyAdapter.fromLobby(
                  players: players,
                  myId: roomProvider.playerId,
                  isHost: roomProvider.isHost,
                  canStart: canStart,
                ),
              ),
              const SizedBox(height: 18),
              if (roomProvider.isHost && !locked)
                DropdownButtonFormField<int>(
                  value: (room['turnDurationSeconds'] as num?)?.toInt() ?? 60,
                  decoration: InputDecoration(
                    labelText: l10n.t('turn_timer'),
                    prefixIcon: const Icon(Icons.timer_outlined),
                  ),
                  items: const [0, 30, 45, 60, 90, 120]
                      .map(
                        (seconds) => DropdownMenuItem<int>(
                          value: seconds,
                          child: Text(
                            seconds == 0
                                ? l10n.t('no_timer')
                                : '$seconds ${l10n.t('seconds')}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (seconds) {
                    if (seconds != null) {
                      roomProvider.sendAction('configure_timer', {
                        'seconds': seconds,
                      });
                    }
                  },
                )
              else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(l10n.t('turn_timer')),
                  subtitle: Text(
                    _timerLabel(
                      (room['turnDurationSeconds'] as num?)?.toInt() ?? 60,
                      l10n,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                l10n.t('choose_team_role'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: team?.name,
                decoration: InputDecoration(
                  labelText: l10n.t('team'),
                  prefixIcon: const Icon(Icons.groups_rounded),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'red',
                    child: Text(l10n.t('red_team')),
                  ),
                  DropdownMenuItem(
                    value: 'blue',
                    child: Text(l10n.t('blue_team')),
                  ),
                ],
                onChanged: locked
                    ? null
                    : (value) {
                        unawaited(
                          AudioManager.instance.playEffect('team_select'),
                        );
                        roomProvider.sendAction('select_team', {'team': value});
                      },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: role?.name,
                decoration: InputDecoration(
                  labelText: l10n.t('role'),
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'spymaster',
                    child: Text(l10n.t('spymaster')),
                  ),
                  DropdownMenuItem(
                    value: 'operative',
                    child: Text(l10n.t('operative')),
                  ),
                ],
                onChanged: locked || team == null
                    ? null
                    : (value) {
                        unawaited(
                          AudioManager.instance.playEffect('role_select'),
                        );
                        roomProvider.sendAction('select_role', {'role': value});
                      },
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.t('players'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    '${players.length} / 8',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...players.map(
                (player) => LobbyPlayerTile(
                  player: player,
                  isMe: player['id'] == roomProvider.playerId,
                  canRemove: roomProvider.isHost && player['host'] != true,
                  onRemove: () => roomProvider.sendAction('remove_player', {
                    'playerId': player['id'],
                  }),
                  l10n: l10n,
                ),
              ),
              const SizedBox(height: 16),
              if (roomProvider.isHost) ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      roomProvider.sendAction('lock_room', {'locked': !locked}),
                  icon: Icon(
                    locked
                        ? Icons.lock_open_rounded
                        : Icons.lock_outline_rounded,
                  ),
                  label: Text(
                    locked ? l10n.t('unlock_room') : l10n.t('lock_room'),
                  ),
                ),
                const SizedBox(height: 10),
                GoldButton(
                  onPressed: canStart
                      ? () => roomProvider.sendAction('start_game')
                      : null,
                  icon: Icons.play_arrow_rounded,
                  label: l10n.t('start_game'),
                ),
                if (!canStart)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      l10n.t('need_four'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ] else ...[
                Center(
                  child: Text(
                    l10n.t('waiting_host'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (roomProvider.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    l10n.t(roomProvider.error!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _timerLabel(int seconds, AppLocalizations l10n) =>
      seconds == 0 ? l10n.t('no_timer') : '$seconds ${l10n.t('seconds')}';

  bool _canStart(List<Map<String, dynamic>> players) {
    if (players.length < 4 || players.length > 8) return false;
    if (players.any(
      (player) => player['team'] == null || player['role'] == null,
    ))
      return false;
    for (final team in ['red', 'blue']) {
      final members = players.where((p) => p['team'] == team).toList();
      if (members.length < 2 ||
          members.where((p) => p['role'] == 'spymaster').length != 1 ||
          members.every((p) => p['role'] != 'operative'))
        return false;
    }
    return true;
  }

  Future<void> _leave(BuildContext context, RoomProvider provider) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('leave_room')),
        content: Text(l10n.t('host_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.t('leave_room')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await provider.leaveRoom();
      if (context.mounted)
        Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}
