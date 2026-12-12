import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../../../core/logging/app_log.dart';
import '../../protocol/lan_protocol.dart';

/// Low-level WebSocket helpers: bounded decoding, safe sending, safe closing.
class SocketIo {
  const SocketIo._();

  /// Decodes one inbound frame into a JSON object, or replies with an error
  /// (closing the socket for oversize/non-text frames) and returns null.
  static Map<String, dynamic>? decode(WebSocket socket, dynamic raw) {
    if (raw is! String || utf8.encode(raw).length > LanLimits.maxMessageBytes) {
      sendError(
        socket,
        LanErrorCode.invalidMessage,
        'Invalid message size or format.',
      );
      unawaited(
        close(socket, WebSocketStatus.policyViolation, 'Invalid message'),
      );
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Reported below together with non-object JSON.
    }
    sendError(
      socket,
      LanErrorCode.invalidJson,
      'Message must be a JSON object.',
    );
    return null;
  }

  static void send(WebSocket socket, Map<String, Object?> message) {
    if (socket.readyState != WebSocket.open) return;
    try {
      socket.add(jsonEncode(message));
    } on Object catch (error) {
      AppLog.warn('send_failed', error);
      unawaited(
        close(socket, WebSocketStatus.internalServerError, 'Send failed'),
      );
    }
  }

  static void sendError(WebSocket socket, String code, String message) => send(
    socket,
    {'type': LanMessage.error, 'code': code, 'message': message},
  );

  static void sendActionError(
    WebSocket socket,
    String requestId,
    String code,
    String message,
  ) => send(socket, {
    'type': LanMessage.actionError,
    'requestId': requestId,
    'code': code,
    'message': message,
  });

  /// Closes [socket]; queued frames are flushed first. Never throws.
  static Future<void> close(WebSocket socket, int code, String reason) async {
    try {
      await socket.close(code, reason).timeout(const Duration(seconds: 2));
    } on TimeoutException {
      AppLog.warn('socket_close_timeout');
    } on Object catch (error) {
      AppLog.warn('socket_close_failed', error);
    }
  }
}
