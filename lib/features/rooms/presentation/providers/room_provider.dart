import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../../../core/audio/audio_manager.dart';
import '../../../game/data/repositories/asset_word_repository.dart';
import '../../data/repositories/lan_room_repository_impl.dart';
import '../../data/services/lan_room_client.dart';
import '../../data/services/lan_room_server.dart';
import '../../domain/entities/room_invitation.dart';
import '../../domain/repositories/room_repository.dart';

class RoomProvider extends ChangeNotifier {
  RoomProvider({RoomRepository? repository})
    : _repository =
          repository ??
          LanRoomRepositoryImpl(
            server: LanRoomServer(words: const AssetWordRepository()),
            client: LanRoomClient(),
          ) {
    _subscription = _repository.events.listen(_onEvent);
  }

  final RoomRepository _repository;
  StreamSubscription<Map<String, dynamic>>? _subscription;
  RoomInvitation? _invitation;
  Map<String, dynamic>? _room;
  Map<String, dynamic>? _game;
  String? _playerId;
  String? _error;
  bool _connecting = false;
  bool _serverOwned = false;
  bool _leaveRequested = false;
  bool _reconnecting = false;
  bool _hostDisconnected = false;
  String? _lastPlayerDeparture;
  int _reconnectAttempts = 0;
  int _lastRevision = -1;
  static const int _maxReconnectAttempts = 5;
  String? _lastHost;
  int? _lastPort;
  String? _lastRoomCode;
  String? _lastNickname;

  RoomInvitation? get invitation => _invitation;
  Map<String, dynamic>? get room => _room;
  Map<String, dynamic>? get game => _game;
  String? get playerId => _playerId;
  String? get error => _error;
  bool get connecting => _connecting;
  bool get isConnected => _repository.isConnected;
  bool get isHost => _room?['hostId'] == _playerId;
  bool get hasGame => _game != null;
  bool get hostDisconnected => _hostDisconnected;
  String? get lastPlayerDeparture => _lastPlayerDeparture;

  Future<RoomInvitation> createRoom({
    required String nickname,
    required String languageCode,
  }) async {
    _setBusy(true);
    _error = null;
    try {
      final invitation = await _repository.createRoom(
        nickname: nickname,
        languageCode: languageCode,
      );
      _serverOwned = true;
      _leaveRequested = false;
      _reconnecting = false;
      _lastHost = '127.0.0.1';
      _lastPort = invitation.port;
      _lastRoomCode = invitation.roomCode;
      _lastNickname = nickname;
      _invitation = invitation;
      notifyListeners();
      return invitation;
    } catch (_) {
      _error = 'connection_failed';
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> joinRoom({
    required String host,
    required int port,
    required String roomCode,
    required String nickname,
    String? sessionToken,
    String? inviteToken,
  }) async {
    _setBusy(true);
    _error = null;
    _serverOwned = false;
    _leaveRequested = false;
    _lastHost = host;
    _lastPort = port;
    _lastRoomCode = roomCode.toUpperCase();
    _lastNickname = nickname;
    try {
      await _repository.connect(
        host: host,
        port: port,
        roomCode: roomCode.toUpperCase(),
        nickname: nickname,
        sessionToken: sessionToken,
        inviteToken: inviteToken,
      );
    } on SocketException {
      _error = 'connection_failed';
      rethrow;
    } catch (error) {
      _error = _errorKeyFromException(error);
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> joinQr({
    required String payload,
    required String nickname,
  }) async {
    final uri = Uri.tryParse(payload.trim());
    if (uri == null ||
        uri.scheme != 'ws' ||
        uri.host.isEmpty ||
        uri.path != '/ws') {
      throw const FormatException('Invalid Daleel QR invitation.');
    }
    final code = uri.queryParameters['room'];
    if (code == null ||
        !RegExp(
          r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$',
        ).hasMatch(code.toUpperCase())) {
      throw const FormatException('Invalid room code in invitation.');
    }
    await joinRoom(
      host: uri.host,
      port: uri.port == 0 ? 4040 : uri.port,
      roomCode: code,
      nickname: nickname,
      inviteToken: uri.queryParameters['invite'],
    );
  }

  void sendAction(String type, [Map<String, Object?> payload = const {}]) {
    try {
      _repository.sendAction(type, payload);
    } on SocketException {
      _error = 'connection_failed';
      notifyListeners();
    } catch (_) {
      _error = 'unknown_error';
      notifyListeners();
    }
  }

  void _onEvent(Map<String, dynamic> event) {
    switch (event['type']) {
      case 'joined':
        _lastRevision = (event['revision'] as num?)?.toInt() ?? -1;
        _playerId = event['playerId']?.toString();
        _applySnapshot(event);
        if (!_reconnecting) {
          unawaited(
            AudioManager.instance.playEffect(
              isHost ? 'room_create' : 'player_join',
              eventId: 'room-joined-${event['playerId']}',
            ),
          );
        }
        _reconnecting = false;
        _reconnectAttempts = 0;
        if (isHost) _hostDisconnected = false;
        _error = null;
        break;
      case 'room_state':
        // Ignore snapshots older than one already applied (stale/out-of-order).
        final revision = (event['revision'] as num?)?.toInt();
        if (revision != null && revision <= _lastRevision) return;
        if (revision != null) _lastRevision = revision;
        _applySnapshot(event);
        break;
      case 'error':
      case 'action_error':
        _error = _errorKey(event['code']?.toString());
        break;
      case 'connection_error':
        _error = 'connection_failed';
        break;
      case 'player_left':
        unawaited(
          AudioManager.instance.playEffect(
            'player_leave',
            eventId:
                'player-left-${event['playerId']}-${DateTime.now().millisecondsSinceEpoch}',
          ),
        );
        _lastPlayerDeparture = event['nickname']?.toString();
        break;
      case 'host_status':
        _hostDisconnected = event['connected'] != true;
        unawaited(
          AudioManager.instance.playEffect(
            event['connected'] == true ? 'player_join' : 'player_leave',
            eventId:
                'host-status-${event['connected']}-${DateTime.now().microsecondsSinceEpoch}',
          ),
        );
        break;
      case 'removed':
        _leaveRequested = true;
        _reconnecting = false;
        _error = 'removed';
        _room = null;
        _game = null;
        break;
      case 'room_closed':
        unawaited(
          AudioManager.instance.playEffect(
            'host_left',
            eventId: 'host-left-${_lastRoomCode ?? 'room'}',
          ),
        );
        _reconnecting = false;
        _leaveRequested = true;
        _error = event['reason'] == 'host_timeout'
            ? 'host_timeout'
            : 'host_left';
        _room = null;
        _game = null;
        _hostDisconnected = true;
        break;
      case 'disconnected':
        _error = 'connection_failed';
        if (!_leaveRequested && !_reconnecting) {
          _reconnecting = true;
          unawaited(
            Future<void>.delayed(const Duration(seconds: 2), _attemptReconnect),
          );
        }
        break;
    }
    notifyListeners();
  }

  void _applySnapshot(Map<String, dynamic> event) {
    if (event['room'] is Map<String, dynamic>) {
      final incoming = Map<String, dynamic>.from(
        event['room'] as Map<String, dynamic>,
      );
      final oldPlayers =
          (_room?['players'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((player) => player['id']?.toString())
              .whereType<String>()
              .toSet();
      final newPlayers =
          (incoming['players'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>();
      for (final player in newPlayers) {
        final id = player['id']?.toString();
        if (oldPlayers.isNotEmpty && id != null && !oldPlayers.contains(id)) {
          unawaited(
            AudioManager.instance.playEffect(
              'player_join',
              eventId: 'player-join-$id',
            ),
          );
        }
      }
      _room = incoming;
    }
    if (event.containsKey('game')) {
      final game = event['game'];
      if (game == null && _game != null && _game?['status'] != 'playing') {
        unawaited(
          AudioManager.instance.playEffect(
            'rematch',
            eventId:
                'rematch-${_lastRoomCode ?? 'room'}-${DateTime.now().microsecondsSinceEpoch}',
          ),
        );
      }
      if (game is Map<String, dynamic>) {
        final receivedAt = DateTime.now().millisecondsSinceEpoch;
        final snapshot = Map<String, dynamic>.from(game);
        final serverTime = (snapshot['serverTimeEpochMs'] as num?)?.toInt();
        snapshot['clockOffsetMs'] = serverTime == null
            ? 0
            : serverTime - receivedAt;
        _game = snapshot;
      } else {
        _game = null;
      }
    }
  }

  Future<void> _attemptReconnect() async {
    if (_leaveRequested ||
        _repository.isConnected ||
        _lastHost == null ||
        _lastPort == null ||
        _lastRoomCode == null ||
        _lastNickname == null) {
      _reconnecting = false;
      return;
    }
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _reconnecting = false;
      _error = 'room_unavailable';
      notifyListeners();
      return;
    }
    _reconnectAttempts++;
    try {
      await _repository.connect(
        host: _lastHost!,
        port: _lastPort!,
        roomCode: _lastRoomCode!,
        nickname: _lastNickname!,
        sessionToken: _repository.sessionToken,
      );
    } catch (_) {
      if (_error == 'session_expired' ||
          _error == 'unauthorized' ||
          _error == 'invalid_invitation') {
        _reconnecting = false;
        _room = null;
        _game = null;
        notifyListeners();
        return;
      }
      _reconnecting = false;
      _error = _reconnectAttempts >= _maxReconnectAttempts
          ? 'room_unavailable'
          : 'reconnect_failed';
      notifyListeners();
      if (!_leaveRequested && _reconnectAttempts < _maxReconnectAttempts) {
        _reconnecting = true;
        unawaited(
          Future<void>.delayed(const Duration(seconds: 4), _attemptReconnect),
        );
      }
    }
  }

  String _errorKey(String? code) => switch (code) {
    'room_full' => 'room_full',
    'room_locked' => 'room_locked',
    'invalid_invitation' => 'invalid_invitation',
    'session_expired' => 'session_expired',
    'unauthorized' => 'unauthorized',
    'rate_limited' => 'rate_limited',
    'rule_rejected' => 'rule_rejected',
    'wrong_room' => 'wrong_room',
    'invalid_nickname' => 'nickname_error',
    'nickname_taken' => 'nickname_taken',
    'invalid_message' || 'invalid_json' || 'invalid_request' => 'unknown_error',
    'host_left' => 'host_left',
    'host_timeout' => 'host_timeout',
    'room_unavailable' => 'room_unavailable',
    _ => 'unknown_error',
  };

  String _errorKeyFromException(Object error) {
    if (error is SocketException || error is TimeoutException)
      return 'connection_failed';
    if (error is! FormatException) return 'unknown_error';
    final message = error.message.replaceFirst('FormatException: ', '').trim();
    final code = message.contains(':') ? message.split(':').first.trim() : null;
    return _errorKey(code);
  }

  void _setBusy(bool value) {
    _connecting = value;
    notifyListeners();
  }

  Future<void> leaveRoom() async {
    _leaveRequested = true;
    _reconnecting = false;
    _reconnectAttempts = 0;
    _hostDisconnected = false;
    _lastPlayerDeparture = null;
    await _repository.disconnect(closeHostServer: _serverOwned);
    _invitation = null;
    _room = null;
    _game = null;
    _playerId = null;
    _lastRevision = -1;
    _error = null;
    _serverOwned = false;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_disposeResources());
    super.dispose();
  }

  Future<void> _disposeResources() async {
    await _subscription?.cancel();
    await _repository.dispose();
  }
}
