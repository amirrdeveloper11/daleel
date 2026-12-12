import 'dart:async';
import 'dart:io';

import '../../../../game/domain/entities/game_player.dart';
import '../../../../game/domain/enums/game_enums.dart';
import '../../protocol/lan_protocol.dart';

/// Server-side record of one player. The socket is replaced on reconnect.
class LanSession {
  LanSession({
    required this.id,
    required this.nickname,
    required this.token,
    required this.isHost,
    DateTime? now,
  }) : expiresAt = (now ?? DateTime.now()).add(LanLimits.sessionLifetime);

  final String id;
  final String nickname;
  final String token;
  final bool isHost;
  Team? team;
  PlayerRole? role;
  WebSocket? socket;
  DateTime expiresAt;
  bool hasConnectedOnce = false;

  /// Timers owned by this session; cancelled whenever the session is removed.
  Timer? hostDisconnectTimer;
  Timer? lobbyDisconnectTimer;

  final Map<String, DateTime> requestIds = <String, DateTime>{};
  final List<DateTime> recentMessages = <DateTime>[];

  /// Last serialized snapshot sent to this player, used to skip duplicates.
  String? lastSnapshotDigest;

  bool get isConnected => socket != null;

  void cancelTimers() {
    hostDisconnectTimer?.cancel();
    hostDisconnectTimer = null;
    lobbyDisconnectTimer?.cancel();
    lobbyDisconnectTimer = null;
  }

  GamePlayer toGamePlayer() => GamePlayer(
    id: id,
    nickname: nickname,
    team: team,
    role: role,
    isConnected: isConnected,
    isHost: isHost,
  );
}
