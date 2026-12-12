import 'guide_tip_engine.dart';

/// Builds a [GuideContext] from the lobby's public player list. Team and
/// role of every player are already visible to everyone in the lobby, so no
/// secret information is involved.
class GuideLobbyAdapter {
  const GuideLobbyAdapter._();

  static GuideContext fromLobby({
    required List<Map<String, dynamic>> players,
    required String? myId,
    required bool isHost,
    required bool canStart,
  }) {
    final me = players.where((p) => p['id'] == myId).firstOrNull;
    return GuideContext(
      isHost: isHost,
      hasTeam: me?['team'] != null,
      hasRole: me?['role'] != null,
      isSpymaster: me?['role'] == 'spymaster',
      connectedPlayers: players.where((p) => p['connected'] == true).length,
      lobbyReady: canStart,
      hasDisconnectedPlayers: players.any((p) => p['connected'] != true),
    );
  }
}
