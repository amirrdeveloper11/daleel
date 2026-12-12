import '../../../../game/domain/enums/game_enums.dart';
import '../../protocol/lan_protocol.dart';
import 'lan_room.dart';
import 'lan_session.dart';

/// Builds the per-player view of the room. The board key is included only for
/// Spymasters while a match is running and for everyone once it has ended.
class SnapshotBuilder {
  const SnapshotBuilder._();

  static Map<String, Object?> room(LanRoom room, LanSession viewer) => {
    'roomCode': room.roomCode,
    'language': room.languageCode,
    'locked': room.locked,
    'turnDurationSeconds': room.turnDurationSeconds,
    'maxPlayers': LanLimits.maxPlayers,
    'hostId': room.host?.id,
    'viewerId': viewer.id,
    'players': room.sessions.values
        .map(
          (item) => {
            'id': item.id,
            'nickname': item.nickname,
            'team': item.team?.name,
            'role': item.role?.name,
            'host': item.isHost,
            'connected': item.isConnected,
          },
        )
        .toList(growable: false),
  };

  static Map<String, Object?>? game(LanRoom room, LanSession viewer) {
    final game = room.game;
    if (game == null) return null;
    final revealAll =
        viewer.role == PlayerRole.spymaster ||
        game.status != GameStatus.playing;
    return game.toWire(revealSecrets: revealAll);
  }
}
