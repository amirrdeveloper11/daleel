import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/entrance.dart';
import '../../../../core/design/player_avatar.dart';
import '../../../../core/localization/app_localizations.dart';

/// One row of the lobby roster. A player counts as "ready" once both a team
/// and a role are chosen (derived from public lobby data, no extra protocol).
class LobbyPlayerTile extends StatelessWidget {
  const LobbyPlayerTile({
    super.key,
    required this.player,
    required this.isMe,
    required this.canRemove,
    required this.onRemove,
    required this.l10n,
  });

  final Map<String, dynamic> player;
  final bool isMe;
  final bool canRemove;
  final VoidCallback onRemove;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final team = player['team']?.toString();
    final role = player['role']?.toString();
    final ready = team != null && role != null;
    final connected = player['connected'] == true;
    final teamLabel = team == 'red'
        ? l10n.t('red_team')
        : team == 'blue'
        ? l10n.t('blue_team')
        : '—';
    final roleLabel = role == 'spymaster'
        ? l10n.t('spymaster')
        : role == 'operative'
        ? l10n.t('operative')
        : '—';
    return Entrance(
      child: AnimatedContainer(
        duration: DmSpace.medium,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: (team == null ? Dm.midnight : Dm.team(team)).withValues(
            alpha: .16,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isMe ? Dm.gold : Dm.team(team).withValues(alpha: .35),
            width: isMe ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            PlayerAvatar(
              name: player['nickname']?.toString() ?? '',
              team: team,
              isHost: player['host'] == true,
              connected: connected,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${player['nickname'] ?? ''}${isMe ? ' • ${l10n.t('you')}' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$teamLabel · $roleLabel',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: DmSpace.medium,
              child: ready
                  ? Container(
                      key: const ValueKey('ready'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Dm.success.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.t('player_ready'),
                        style: const TextStyle(
                          color: Dm.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  : Text(
                      l10n.t('player_choosing'),
                      key: const ValueKey('choosing'),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
            ),
            if (canRemove)
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}
