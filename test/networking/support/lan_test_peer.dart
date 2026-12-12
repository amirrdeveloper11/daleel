import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A scripted WebSocket client for server tests. Messages are buffered so
/// tests never depend on the exact number of intermediate snapshots.
class TestPeer {
  TestPeer._(this.socket) {
    socket.listen(
      (dynamic raw) =>
          messages.add(jsonDecode(raw as String) as Map<String, dynamic>),
      onDone: () => closed = true,
      onError: (Object _) => closed = true,
    );
  }

  final WebSocket socket;
  final List<Map<String, dynamic>> messages = [];
  bool closed = false;
  int _cursor = 0;
  int _requestCounter = 0;
  String? token;
  String? playerId;

  static Future<TestPeer> connect(int port) async =>
      TestPeer._(await WebSocket.connect('ws://127.0.0.1:$port/ws'));

  static Future<TestPeer> join(
    int port, {
    required String roomCode,
    String? inviteToken,
    String? nickname,
    String? sessionToken,
  }) async {
    final peer = await connect(port);
    peer.send({
      'type': 'join',
      'roomCode': roomCode,
      if (inviteToken != null) 'inviteToken': inviteToken,
      if (nickname != null) 'nickname': nickname,
      if (sessionToken != null) 'sessionToken': sessionToken,
    });
    return peer;
  }

  void send(Object message) =>
      socket.add(message is String ? message : jsonEncode(message));

  /// Sends an authenticated action and returns its request id.
  String act(
    String type, [
    Map<String, Object?> payload = const {},
    String? requestId,
  ]) {
    final id = requestId ?? 'req-${_requestCounter++}';
    send({
      'type': type,
      'sessionToken': token,
      'requestId': id,
      'payload': payload,
    });
    return id;
  }

  /// Waits for (and consumes) the next message matching [test].
  Future<Map<String, dynamic>> waitFor(
    bool Function(Map<String, dynamic>) test, {
    Duration timeout = const Duration(seconds: 5),
    String? reason,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      while (_cursor < messages.length) {
        final message = messages[_cursor++];
        if (test(message)) {
          if (message['type'] == 'joined') {
            token = message['sessionToken'] as String?;
            playerId = message['playerId'] as String?;
          }
          return message;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw TimeoutException(
      'No matching message${reason == null ? '' : ' ($reason)'}. Received: ${messages.skip(_cursor).map((m) => m['type']).toList()}',
    );
  }

  Future<Map<String, dynamic>> waitForType(String type) =>
      waitFor((m) => m['type'] == type, reason: type);

  Future<Map<String, dynamic>> joined() => waitForType('joined');

  /// Result of [act]: ack or action_error for [requestId].
  Future<Map<String, dynamic>> result(String requestId) => waitFor(
    (m) =>
        (m['type'] == 'ack' || m['type'] == 'action_error') &&
        m['requestId'] == requestId,
    reason: 'result of $requestId',
  );

  Future<Map<String, dynamic>> actAndWait(
    String type, [
    Map<String, Object?> payload = const {},
  ]) => result(act(type, payload));

  /// Latest room_state received so far (or null).
  Map<String, dynamic>? get latestState =>
      messages
          .lastWhere(
            (m) => m['type'] == 'room_state' || m['type'] == 'joined',
            orElse: () => <String, dynamic>{},
          )
          .isEmpty
      ? null
      : messages.lastWhere(
          (m) => m['type'] == 'room_state' || m['type'] == 'joined',
        );

  Future<Map<String, dynamic>> stateWhere(
    bool Function(Map<String, dynamic> state) test,
  ) {
    // Looks at already-received snapshots first, then waits for new ones.
    final existing = messages
        .where((m) => m['type'] == 'room_state' || m['type'] == 'joined')
        .toList()
        .reversed;
    for (final m in existing) {
      if (test(m)) return Future.value(m);
    }
    return waitFor(
      (m) => (m['type'] == 'room_state') && test(m),
      reason: 'matching state',
    );
  }

  List<Map<String, dynamic>> players(Map<String, dynamic> state) =>
      ((state['room'] as Map<String, dynamic>)['players'] as List)
          .cast<Map<String, dynamic>>();

  int count(String type) => messages.where((m) => m['type'] == type).length;

  Future<void> close() async {
    if (!closed) {
      try {
        await socket.close().timeout(const Duration(seconds: 2));
      } on TimeoutException {
        // Server already gone.
      }
    }
  }

  /// Drops the connection without a `leave_room` message.
  Future<void> drop() => close();
}

/// Deterministic clock shared by the server and its engine in tests.
class FakeClock {
  FakeClock([DateTime? start]) : _now = start ?? DateTime.utc(2030, 1, 1, 12);
  DateTime _now;
  DateTime call() => _now;
  void advance(Duration d) => _now = _now.add(d);
}
