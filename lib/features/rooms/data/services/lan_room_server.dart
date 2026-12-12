import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../../core/logging/app_log.dart';
import '../../../../core/utils/secure_random.dart';
import '../../../../core/utils/validators.dart';
import '../../../game/domain/repositories/word_repository.dart';
import '../../../game/domain/services/game_engine.dart';
import '../protocol/lan_protocol.dart';
import 'server/action_envelope.dart';
import 'server/default_words.dart';
import 'server/join_authenticator.dart';
import 'server/lan_room.dart';
import 'server/lan_session.dart';
import 'server/local_address.dart';
import 'server/request_guard.dart';
import 'server/snapshot_builder.dart';
import 'server/socket_io.dart';

typedef CreatedRoom = ({
  String address,
  int port,
  String hostId,
  String hostToken,
  String inviteToken,
  String roomCode,
});

/// Host-authoritative LAN server: owns sockets, authentication, timers and
/// message delivery. Game and lobby rules live in [LanRoom].
class LanRoomServer {
  LanRoomServer({
    WordRepository? words,
    GameEngine? engine,
    DateTime Function()? clock,
    Duration hostReconnectGrace = const Duration(seconds: 20),
    Duration lobbyDisconnectGrace = const Duration(seconds: 15),
  }) : _wordRepository = words,
       _clock = clock ?? DateTime.now,
       _engine = engine ?? GameEngine(clock: clock),
       _hostReconnectGrace = hostReconnectGrace,
       _lobbyDisconnectGrace = lobbyDisconnectGrace,
       _throttle = JoinThrottle(clock: clock);

  final WordRepository? _wordRepository;
  final DateTime Function() _clock;
  final GameEngine _engine;
  final Duration _hostReconnectGrace;
  final Duration _lobbyDisconnectGrace;
  final JoinThrottle _throttle;
  final SecureRandomValues _secure = SecureRandomValues();

  HttpServer? _httpServer;
  LanRoom? _room;
  JoinAuthenticator? _auth;
  final Map<WebSocket, LanSession> _socketSessions = <WebSocket, LanSession>{};
  final Set<WebSocket> _pendingSockets = <WebSocket>{};
  bool _disposed = false;
  int _revision = 0;
  Timer? _turnTimer;

  bool get isRunning => _httpServer != null;
  int get port => _httpServer?.port ?? 0;
  String get roomCode => _room?.roomCode ?? '';

  // ---------------------------------------------------------------- lifecycle

  Future<CreatedRoom> createRoom({
    required String nickname,
    required String languageCode,
  }) async {
    await close();
    _disposed = false;
    final language = languageCode == 'ar' ? 'ar' : 'en';
    final words =
        await (_wordRepository?.loadWords(language) ??
            Future.value(defaultBoardWords));
    final room = LanRoom(
      roomCode: _secure.roomCode(),
      inviteToken: _secure.token(24),
      languageCode: language,
      words: words,
      engine: _engine,
      clock: _clock,
    );
    final hostId = _secure.token(9);
    final hostToken = _secure.token(32);
    room.sessions[hostId] = LanSession(
      id: hostId,
      nickname: Validators.nickname(nickname),
      token: hostToken,
      isHost: true,
      now: _clock(),
    );
    final server = await _bindServer();
    _room = room;
    _auth = JoinAuthenticator(room: room, secure: _secure, clock: _clock);
    _revision = 0;
    _throttle.clear();
    _httpServer = server;
    server.listen(
      _handleHttpRequest,
      onError: (Object error, [StackTrace? stack]) =>
          AppLog.warn('http_server_error', error),
    );
    return (
      address: await LocalAddress.discover(),
      port: server.port,
      hostId: hostId,
      hostToken: hostToken,
      inviteToken: room.inviteToken,
      roomCode: room.roomCode,
    );
  }

  Future<HttpServer> _bindServer() async {
    Object? lastError;
    for (var candidate = 4040; candidate <= 4045; candidate++) {
      try {
        return await HttpServer.bind(
          InternetAddress.anyIPv4,
          candidate,
          shared: false,
        );
      } on SocketException catch (error) {
        lastError = error;
      }
    }
    throw SocketException('Could not open a local game port: $lastError');
  }

  /// Informs every connected guest, then closes the room. LAN rooms cannot
  /// migrate: the authoritative state lives only in this process.
  Future<void> closeRoom({String reason = 'host_left'}) async {
    if (_disposed) return;
    _disposed = true;
    _cancelAllTimers();
    for (final session in _room?.sessions.values ?? const <LanSession>[]) {
      final socket = session.socket;
      if (socket != null && !session.isHost) {
        SocketIo.send(socket, {
          'type': LanMessage.roomClosed,
          'reason': reason,
          'message': reason == 'host_timeout'
              ? 'The host did not reconnect. The room has been closed.'
              : 'The host has left the room.',
        });
      }
    }
    // WebSocket.close flushes queued frames first, so room_closed arrives
    // before the close frame without any artificial delay.
    await close();
  }

  Future<void> close() async {
    _disposed = true;
    _cancelAllTimers();
    final sockets = <WebSocket>{..._socketSessions.keys, ..._pendingSockets};
    await Future.wait(
      sockets.map(
        (s) => SocketIo.close(s, WebSocketStatus.goingAway, 'Host closed room'),
      ),
    );
    _pendingSockets.clear();
    _socketSessions.clear();
    _room?.sessions.clear();
    final server = _httpServer;
    _httpServer = null;
    if (server != null) await server.close(force: true);
  }

  void _cancelAllTimers() {
    _turnTimer?.cancel();
    _turnTimer = null;
    for (final session in _room?.sessions.values ?? const <LanSession>[]) {
      session.cancelTimers();
    }
  }

  // ------------------------------------------------------------ HTTP / socket

  Future<void> _handleHttpRequest(HttpRequest request) async {
    final response = request.response;
    if (_disposed) {
      response.statusCode = HttpStatus.serviceUnavailable;
      await response.close();
      return;
    }
    if (request.uri.path == '/health' && request.method == 'GET') {
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode({'ok': true}));
      await response.close();
      return;
    }
    final remote = request.connectionInfo?.remoteAddress.address ?? 'unknown';
    if (request.uri.path != '/ws' ||
        !WebSocketTransformer.isUpgradeRequest(request)) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    if (_pendingSockets.length >= LanLimits.maxPendingSockets ||
        _throttle.isBlocked(remote)) {
      response.statusCode = HttpStatus.tooManyRequests;
      await response.close();
      return;
    }
    try {
      _handleSocket(await WebSocketTransformer.upgrade(request), remote);
    } on Object catch (error) {
      AppLog.warn('upgrade_failed', error);
      response.statusCode = HttpStatus.badRequest;
      await response.close();
    }
  }

  void _handleSocket(WebSocket socket, String remote) {
    LanSession? session;
    var failedJoins = 0;
    // Dead peers (host phone out of range, app killed) are detected by missed
    // pongs instead of lingering as "connected" players.
    socket.pingInterval = LanLimits.heartbeatInterval;
    _pendingSockets.add(socket);
    final authTimer = Timer(LanLimits.authTimeout, () {
      if (session == null) {
        unawaited(
          SocketIo.close(
            socket,
            WebSocketStatus.policyViolation,
            'Join timeout',
          ),
        );
      }
    });

    void finished() {
      authTimer.cancel();
      _pendingSockets.remove(socket);
      _onDisconnected(socket, session);
    }

    socket.listen(
      (dynamic raw) {
        final message = SocketIo.decode(socket, raw);
        final room = _room;
        if (message == null || room == null || _disposed) return;
        if (session == null) {
          final joined = _authenticate(socket, message);
          if (joined != null) {
            session = joined;
            authTimer.cancel();
            return;
          }
          _throttle.recordFailure(remote);
          if (++failedJoins >= LanLimits.maxFailedJoinsPerSocket) {
            unawaited(
              SocketIo.close(
                socket,
                WebSocketStatus.policyViolation,
                'Too many failed joins',
              ),
            );
          }
          return;
        }
        if (identical(session!.socket, socket))
          _handleAction(session!, message);
      },
      onDone: finished,
      onError: (Object error) {
        AppLog.warn('socket_error', error);
        finished();
      },
      cancelOnError: true,
    );
  }

  // --------------------------------------------------------------------- join

  /// Authenticates [message]; on success attaches the socket, replies with
  /// `joined` and returns the session, otherwise replies with an error.
  LanSession? _authenticate(WebSocket socket, Map<String, dynamic> message) {
    final room = _room!;
    _pruneExpiredDisconnectedSessions(room);
    final result = _auth!.authenticate(message);
    final session = result.session;
    if (session == null) {
      SocketIo.sendError(socket, result.code!, result.message!);
      return null;
    }
    final previous = session.socket;
    if (previous != null) {
      _socketSessions.remove(previous);
      unawaited(
        SocketIo.close(
          previous,
          WebSocketStatus.goingAway,
          'Session moved to another connection',
        ),
      );
    }
    session.cancelTimers();
    final hostReturned = session.isHost && session.hasConnectedOnce;
    session.socket = socket;
    session.hasConnectedOnce = true;
    session.expiresAt = _clock().add(LanLimits.sessionLifetime);
    _pendingSockets.remove(socket);
    _socketSessions[socket] = session;

    final roomView = SnapshotBuilder.room(room, session);
    final gameView = SnapshotBuilder.game(room, session);
    session.lastSnapshotDigest = jsonEncode({
      'room': roomView,
      'game': gameView,
    });
    SocketIo.send(socket, {
      'type': LanMessage.joined,
      'playerId': session.id,
      'sessionToken': session.token,
      'revision': _revision,
      'room': roomView,
      'game': gameView == null ? null : _withServerTime(gameView),
    });
    if (hostReturned) {
      _broadcastEvent({'type': LanMessage.hostStatus, 'connected': true});
    }
    _broadcastRoom();
    return session;
  }

  void _pruneExpiredDisconnectedSessions(LanRoom room) {
    final now = _clock();
    final expired = room.sessions.values
        .where((s) => !s.isConnected && s.expiresAt.isBefore(now))
        .toList(growable: false);
    for (final session in expired) {
      session.cancelTimers();
      room.sessions.remove(session.id);
    }
  }

  // ------------------------------------------------------------------ actions

  void _handleAction(LanSession session, Map<String, dynamic> message) {
    final socket = session.socket;
    final room = _room;
    if (_disposed || socket == null || room == null) return;
    final result = ActionEnvelopeValidator.validate(session, message, _clock());
    final envelope = result.envelope;
    if (envelope == null) {
      final duplicate = result.duplicateOf;
      if (duplicate != null) {
        SocketIo.send(socket, {
          'type': LanMessage.ack,
          'requestId': duplicate,
          'duplicate': true,
        });
        return;
      }
      // In-session failures keep the original `action_error` wire type.
      SocketIo.sendActionError(
        socket,
        message['requestId']?.toString() ?? '',
        result.code!,
        result.message!,
      );
      if (result.closeSocket) {
        unawaited(
          SocketIo.close(
            socket,
            WebSocketStatus.policyViolation,
            'Session expired',
          ),
        );
      }
      return;
    }
    final type = envelope.type;
    final payload = envelope.payload;
    final requestId = envelope.requestId;
    try {
      if (_expireTurn(room) && LanAction.gameplay.contains(type)) {
        throw const GameRuleException(
          'The turn timer expired before this action arrived.',
        );
      }
      if (_perform(room, session, type, payload, requestId)) return;
      SocketIo.send(socket, {'type': LanMessage.ack, 'requestId': requestId});
      _broadcastRoom();
    } on GameRuleException catch (error) {
      SocketIo.sendActionError(
        socket,
        requestId,
        LanErrorCode.ruleRejected,
        error.message,
      );
    } on Object catch (error) {
      AppLog.warn('action_failed', error);
      SocketIo.sendActionError(
        socket,
        requestId,
        LanErrorCode.invalidAction,
        'The action could not be processed.',
      );
    }
  }

  /// Runs one validated action. Returns true when the action already produced
  /// its own reply (so no generic ack/broadcast must follow).
  bool _perform(
    LanRoom room,
    LanSession session,
    String type,
    Map<String, dynamic> payload,
    String requestId,
  ) {
    switch (type) {
      case LanAction.selectTeam:
        room.selectTeam(session, payload);
      case LanAction.selectRole:
        room.selectRole(session, payload);
      case LanAction.configureTimer:
        room.configureTimer(session, payload);
      case LanAction.lockRoom:
        room.setLocked(session, payload);
      case LanAction.removePlayer:
        _kick(room.removePlayer(session, payload));
      case LanAction.startGame:
        room.startGame(session);
        _scheduleTurnTimeout();
      case LanAction.submitClue:
        room.submitClue(session, payload);
      case LanAction.guessCard:
        room.guessCard(session, payload);
        _scheduleTurnTimeout();
      case LanAction.endTurn:
        room.endTurn(session);
        _scheduleTurnTimeout();
      case LanAction.replay:
        _turnTimer?.cancel();
        _turnTimer = null;
        room.replay(session).forEach(_startLobbyGrace);
      case LanAction.leaveRoom:
        _leaveRoom(room, session, requestId);
        return true;
      case LanAction.ping:
        SocketIo.send(session.socket!, {'type': LanMessage.pong});
        return true;
      default:
        throw const GameRuleException('Unsupported action.');
    }
    return false;
  }

  void _kick(LanSession target) {
    final socket = target.socket;
    if (socket != null) {
      _socketSessions.remove(socket);
      target.socket = null;
      SocketIo.send(socket, {'type': LanMessage.removed});
      unawaited(
        SocketIo.close(
          socket,
          WebSocketStatus.policyViolation,
          'Removed by host',
        ),
      );
    }
    _announceDeparture(target, temporary: false);
  }

  void _leaveRoom(LanRoom room, LanSession session, String requestId) {
    if (session.isHost) {
      unawaited(closeRoom(reason: 'host_left'));
      return;
    }
    final socket = session.socket!;
    SocketIo.send(socket, {'type': LanMessage.ack, 'requestId': requestId});
    _socketSessions.remove(socket);
    session.socket = null;
    session.lastSnapshotDigest = null;
    // In a running match the seat is kept so the player can rejoin; in the
    // lobby a deliberate exit frees the slot immediately.
    final inLobby = room.game == null;
    if (inLobby) {
      session.cancelTimers();
      room.sessions.remove(session.id);
    }
    unawaited(
      SocketIo.close(socket, WebSocketStatus.normalClosure, 'Player left'),
    );
    _announceDeparture(session, temporary: !inLobby);
  }

  void _announceDeparture(LanSession session, {required bool temporary}) {
    _broadcastEvent({
      'type': LanMessage.playerLeft,
      'playerId': session.id,
      'nickname': session.nickname,
      'temporary': temporary,
    });
    _broadcastRoom();
  }

  // -------------------------------------------------------------- disconnects

  void _onDisconnected(WebSocket socket, LanSession? session) {
    _socketSessions.remove(socket);
    if (_disposed || session == null || !identical(session.socket, socket)) {
      return;
    }
    session.socket = null;
    session.lastSnapshotDigest = null;
    session.expiresAt = _clock().add(LanLimits.sessionLifetime);
    if (session.isHost) {
      _broadcastRoom();
      _broadcastEvent({'type': LanMessage.hostStatus, 'connected': false});
      // The host process may only have lost its loopback socket. Allow a short
      // recovery window, then close explicitly instead of orphaning guests.
      session.hostDisconnectTimer?.cancel();
      session.hostDisconnectTimer = Timer(_hostReconnectGrace, () {
        if (_disposed || session.isConnected) return;
        unawaited(closeRoom(reason: 'host_timeout'));
      });
      return;
    }
    _broadcastEvent({
      'type': LanMessage.playerLeft,
      'playerId': session.id,
      'nickname': session.nickname,
      'temporary': true,
    });
    if (_room?.game == null) _startLobbyGrace(session);
    _broadcastRoom();
  }

  /// Removes a disconnected lobby player if they do not return in time.
  void _startLobbyGrace(LanSession session) {
    session.lobbyDisconnectTimer?.cancel();
    session.lobbyDisconnectTimer = Timer(_lobbyDisconnectGrace, () {
      final room = _room;
      if (_disposed ||
          room == null ||
          session.isConnected ||
          room.game != null) {
        return;
      }
      if (!identical(room.sessions[session.id], session)) return;
      room.sessions.remove(session.id);
      _broadcastRoom();
    });
  }

  // -------------------------------------------------------------------- timer

  bool _expireTurn(LanRoom room) {
    if (!room.expireTurnIfNeeded()) return false;
    _scheduleTurnTimeout();
    _broadcastRoom();
    return true;
  }

  void _scheduleTurnTimeout() {
    _turnTimer?.cancel();
    _turnTimer = null;
    final room = _room;
    final game = room?.game;
    final deadline = game?.turnDeadlineEpochMs;
    if (room == null ||
        game == null ||
        deadline == null ||
        game.turnDurationSeconds <= 0) {
      return;
    }
    final turn = game.turnNumber;
    final remaining = deadline - _clock().millisecondsSinceEpoch;
    _turnTimer = Timer(
      Duration(milliseconds: remaining > 0 ? remaining : 0),
      () {
        if (_disposed) return;
        try {
          if (room.timeoutIfCurrent(turn, deadline)) {
            _scheduleTurnTimeout();
            _broadcastRoom();
          }
        } on GameRuleException {
          // Fired marginally before the engine clock reached the deadline.
          _scheduleTurnTimeout();
        }
      },
    );
  }

  // ---------------------------------------------------------------- messaging

  void _broadcastEvent(Map<String, Object?> event) {
    for (final socket in _socketSessions.keys.toList()) {
      SocketIo.send(socket, event);
    }
  }

  /// Sends each player their own filtered snapshot, skipping players whose
  /// view has not changed since the last message they received.
  void _broadcastRoom() {
    final room = _room;
    if (_disposed || room == null) return;
    _revision++;
    for (final entry in _socketSessions.entries.toList()) {
      final session = entry.value;
      final roomView = SnapshotBuilder.room(room, session);
      final gameView = SnapshotBuilder.game(room, session);
      final digest = jsonEncode({'room': roomView, 'game': gameView});
      if (digest == session.lastSnapshotDigest) continue;
      session.lastSnapshotDigest = digest;
      SocketIo.send(entry.key, {
        'type': LanMessage.roomState,
        'revision': _revision,
        'room': roomView,
        'game': gameView == null ? null : _withServerTime(gameView),
      });
    }
  }

  Map<String, Object?> _withServerTime(Map<String, Object?> game) => {
    ...game,
    'serverTimeEpochMs': _clock().millisecondsSinceEpoch,
  };
}
