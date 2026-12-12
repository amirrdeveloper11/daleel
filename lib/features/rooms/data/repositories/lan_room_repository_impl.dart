import 'dart:io';

import '../../../../core/logging/app_log.dart';
import '../../domain/entities/room_invitation.dart';
import '../protocol/lan_protocol.dart';
import '../../domain/repositories/room_repository.dart';
import '../services/lan_room_client.dart';
import '../services/lan_room_server.dart';

class LanRoomRepositoryImpl implements RoomRepository {
  LanRoomRepositoryImpl({
    required LanRoomServer server,
    required LanRoomClient client,
  }) : _server = server,
       _client = client;

  final LanRoomServer _server;
  final LanRoomClient _client;

  @override
  Stream<Map<String, dynamic>> get events => _client.events;
  @override
  String? get sessionToken => _client.sessionToken;
  @override
  String? get playerId => _client.playerId;
  @override
  bool get isConnected => _client.isConnected;

  @override
  Future<RoomInvitation> createRoom({
    required String nickname,
    required String languageCode,
  }) async {
    try {
      final result = await _server.createRoom(
        nickname: nickname,
        languageCode: languageCode,
      );
      final invitation = RoomInvitation(
        roomCode: result.roomCode,
        hostToken: result.hostToken,
        inviteToken: result.inviteToken,
        hostPlayerId: result.hostId,
        hostAddress: result.address,
        port: result.port,
      );
      await _client.connect(
        host: '127.0.0.1',
        port: invitation.port,
        roomCode: invitation.roomCode,
        nickname: nickname,
        sessionToken: invitation.hostToken,
      );
      return invitation;
    } catch (_) {
      await _server.close();
      rethrow;
    }
  }

  @override
  Future<void> connect({
    required String host,
    required int port,
    required String roomCode,
    required String nickname,
    String? sessionToken,
    String? inviteToken,
  }) => _client.connect(
    host: host,
    port: port,
    roomCode: roomCode,
    nickname: nickname,
    sessionToken: sessionToken,
    inviteToken: inviteToken,
  );

  @override
  void sendAction(String type, [Map<String, Object?> payload = const {}]) =>
      _client.sendAction(type, payload);

  @override
  Future<void> disconnect({bool closeHostServer = false}) async {
    if (closeHostServer) {
      await _server.closeRoom(reason: 'host_left');
    } else {
      _sendLeave();
    }
    await _client.disconnect();
  }

  @override
  Future<void> dispose() async {
    if (_server.isRunning) {
      await _server.closeRoom(reason: 'host_left');
    } else {
      _sendLeave();
    }
    await _client.dispose();
    await _server.close();
  }

  /// Tells the host this guest is leaving on purpose. The frame is queued
  /// before the close frame, so ordering guarantees the host sees it first.
  void _sendLeave() {
    if (!_client.isConnected) return;
    try {
      _client.sendAction(LanAction.leaveRoom);
    } on SocketException catch (error) {
      AppLog.warn('leave_send_failed', error);
    }
  }
}
