import '../enums/game_enums.dart';

class GamePlayer {
  const GamePlayer({
    required this.id,
    required this.nickname,
    this.team,
    this.role,
    this.isConnected = true,
    this.isHost = false,
  });

  final String id;
  final String nickname;
  final Team? team;
  final PlayerRole? role;
  final bool isConnected;
  final bool isHost;

  GamePlayer copyWith({
    String? nickname,
    Team? team,
    bool clearTeam = false,
    PlayerRole? role,
    bool clearRole = false,
    bool? isConnected,
  }) => GamePlayer(
    id: id,
    nickname: nickname ?? this.nickname,
    team: clearTeam ? null : team ?? this.team,
    role: clearRole ? null : role ?? this.role,
    isConnected: isConnected ?? this.isConnected,
    isHost: isHost,
  );
}
