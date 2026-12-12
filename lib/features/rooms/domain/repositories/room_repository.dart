import 'dart:async';
import '../entities/room_invitation.dart';

abstract interface class RoomRepository {
  Stream<Map<String, dynamic>> get events;
  String? get sessionToken;
  String? get playerId;
  bool get isConnected;

  Future<RoomInvitation> createRoom({
    required String nickname,
    required String languageCode,
  });
  Future<void> connect({
    required String host,
    required int port,
    required String roomCode,
    required String nickname,
    String? sessionToken,
    String? inviteToken,
  });
  void sendAction(String type, [Map<String, Object?> payload = const {}]);
  Future<void> disconnect({bool closeHostServer = false});
  Future<void> dispose();
}
