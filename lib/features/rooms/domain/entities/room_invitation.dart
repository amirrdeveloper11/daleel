class RoomInvitation {
  const RoomInvitation({
    required this.roomCode,
    required this.hostToken,
    required this.inviteToken,
    required this.hostPlayerId,
    required this.hostAddress,
    required this.port,
  });

  final String roomCode;
  final String hostToken;
  final String inviteToken;
  final String hostPlayerId;
  final String hostAddress;
  final int port;

  String get webSocketUrl => 'ws://$hostAddress:$port/ws';
  String get qrPayload => '$webSocketUrl?room=$roomCode&invite=$inviteToken';
}
