import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../../core/logging/app_log.dart';
import '../../../../core/utils/secure_random.dart';
import '../protocol/lan_protocol.dart';

class LanRoomClient {
  static const int _maxInboundChars = 65536;

  final SecureRandomValues _secure = SecureRandomValues();
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  String? _sessionToken;
  String? _playerId;
  Completer<void>? _joinCompleter;
  bool _closing = false;
  bool _disposed = false;

  Stream<Map<String, dynamic>> get events => _events.stream;
  String? get sessionToken => _sessionToken;
  String? get playerId => _playerId;
  bool get isConnected => _socket?.readyState == WebSocket.open;

  Future<void> connect({
    required String host,
    required int port,
    required String roomCode,
    required String nickname,
    String? sessionToken,
    String? inviteToken,
  }) async {
    await disconnect();
    _closing = false;
    if (sessionToken == null) {
      _sessionToken = null;
      _playerId = null;
    } else {
      _sessionToken = sessionToken;
    }
    final uri = Uri(scheme: 'ws', host: host, port: port, path: '/ws');
    final socket = await WebSocket.connect(
      uri.toString(),
    ).timeout(const Duration(seconds: 8));
    // Missed pongs close the socket, so a vanished host is noticed in seconds
    // instead of whenever the operating system gives up on the TCP connection.
    socket.pingInterval = LanLimits.heartbeatInterval;
    final joinCompleter = Completer<void>();
    _joinCompleter = joinCompleter;
    _socket = socket;
    final normalizedRoomCode = roomCode.toUpperCase();
    _subscription = socket.listen(
      _onMessage,
      onError: (Object error, StackTrace stack) {
        _completeJoinError(SocketException(error.toString()));
        _emit({'type': 'connection_error', 'message': error.toString()});
      },
      onDone: () {
        _completeJoinError(
          const SocketException(
            'Host closed the connection before accepting the join.',
          ),
        );
        if (!_closing) _emit({'type': 'disconnected'});
      },
      cancelOnError: true,
    );
    try {
      socket.add(
        jsonEncode({
          'type': 'join',
          'roomCode': normalizedRoomCode,
          'nickname': nickname,
          if (sessionToken != null) 'sessionToken': sessionToken,
          if (inviteToken != null) 'inviteToken': inviteToken,
        }),
      );
      await joinCompleter.future.timeout(const Duration(seconds: 9));
    } catch (_) {
      await disconnect();
      rethrow;
    } finally {
      if (identical(_joinCompleter, joinCompleter)) _joinCompleter = null;
    }
  }

  void _onMessage(dynamic raw) {
    if (raw is! String || raw.length > _maxInboundChars) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['type'] == 'joined') {
        _sessionToken = decoded['sessionToken']?.toString();
        _playerId = decoded['playerId']?.toString();
        if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
          _joinCompleter!.complete();
        }
      } else if (decoded['type'] == 'error' &&
          _joinCompleter != null &&
          !_joinCompleter!.isCompleted) {
        final code = decoded['code']?.toString() ?? 'join_rejected';
        final message =
            decoded['message']?.toString() ??
            'The host rejected this invitation.';
        _joinCompleter!.completeError(FormatException('$code: $message'));
      }
      _emit(decoded);
    } on FormatException {
      _emit({'type': 'protocol_error', 'message': 'Invalid server response.'});
    }
  }

  void _emit(Map<String, dynamic> event) {
    if (!_disposed && !_events.isClosed) _events.add(event);
  }

  void _completeJoinError(Object error) {
    final completer = _joinCompleter;
    if (completer != null && !completer.isCompleted)
      completer.completeError(error);
  }

  void sendAction(String type, [Map<String, Object?> payload = const {}]) {
    final socket = _socket;
    final token = _sessionToken;
    if (socket == null ||
        socket.readyState != WebSocket.open ||
        token == null) {
      throw const SocketException('Not connected to a game room.');
    }
    socket.add(
      jsonEncode({
        'type': type,
        'sessionToken': token,
        'requestId': _secure.token(8),
        'payload': payload,
      }),
    );
  }

  Future<void> disconnect() async {
    _closing = true;
    _completeJoinError(
      const SocketException('Connection was closed before joining.'),
    );
    final socket = _socket;
    final subscription = _subscription;
    _socket = null;
    _subscription = null;
    if (socket != null) {
      // Closing before cancelling lets any frame queued just before (such as
      // `leave_room`) reach the host ahead of the close frame.
      try {
        await socket
            .close(WebSocketStatus.normalClosure, 'Client disconnected')
            .timeout(const Duration(seconds: 2));
      } on TimeoutException {
        AppLog.warn('client_close_timeout');
      } on Object catch (error) {
        AppLog.warn('client_close_failed', error);
      }
    }
    await subscription?.cancel();
  }

  Future<void> dispose() async {
    await disconnect();
    _disposed = true;
    await _events.close();
  }
}
