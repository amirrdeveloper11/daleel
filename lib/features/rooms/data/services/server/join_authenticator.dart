import '../../../../../core/utils/secure_random.dart';
import '../../../../../core/utils/validators.dart';
import '../../protocol/lan_protocol.dart';
import 'lan_room.dart';
import 'lan_session.dart';

typedef JoinResult = ({LanSession? session, String? code, String? message});

/// Decides whether a `join` message may enter the room. It never touches
/// sockets: the server attaches the socket only after a successful result.
class JoinAuthenticator {
  JoinAuthenticator({
    required this.room,
    required SecureRandomValues secure,
    required DateTime Function() clock,
  }) : _secure = secure,
       _clock = clock;

  final LanRoom room;
  final SecureRandomValues _secure;
  final DateTime Function() _clock;

  JoinResult authenticate(Map<String, dynamic> message) {
    if (message['type'] != LanMessage.join) {
      return _fail(
        LanErrorCode.joinRequired,
        'Join the room before sending actions.',
      );
    }
    if (message['roomCode']?.toString().toUpperCase() != room.roomCode) {
      return _fail(LanErrorCode.wrongRoom, 'Room code is incorrect.');
    }
    final token = message['sessionToken']?.toString() ?? '';
    final invite = message['inviteToken'];
    if (token.isEmpty && invite != null && invite != room.inviteToken) {
      return _fail(
        LanErrorCode.invalidInvitation,
        'Invitation token is invalid.',
      );
    }
    return token.isNotEmpty ? _resume(token) : _newGuest(message);
  }

  JoinResult _resume(String token) {
    final existing = room.sessions.values
        .where((s) => constantTimeEquals(s.token, token))
        .firstOrNull;
    if (existing == null || existing.expiresAt.isBefore(_clock())) {
      return _fail(
        LanErrorCode.sessionExpired,
        'This player session has expired. Join as a new player.',
      );
    }
    return (session: existing, code: null, message: null);
  }

  JoinResult _newGuest(Map<String, dynamic> message) {
    if (room.locked) {
      return _fail(LanErrorCode.roomLocked, 'The host has locked this room.');
    }
    if (room.isFull) {
      return _fail(LanErrorCode.roomFull, 'This room already has 8 players.');
    }
    final String nickname;
    try {
      nickname = Validators.nickname(message['nickname']?.toString() ?? '');
    } on FormatException catch (error) {
      return _fail(LanErrorCode.invalidNickname, error.message);
    }
    final key = Validators.nicknameKey(nickname);
    if (room.sessions.values.any(
      (s) => Validators.nicknameKey(s.nickname) == key,
    )) {
      return _fail(
        LanErrorCode.nicknameTaken,
        'That nickname is already used in this room.',
      );
    }
    final session = LanSession(
      id: _secure.token(9),
      nickname: nickname,
      token: _secure.token(32),
      isHost: false,
      now: _clock(),
    );
    room.sessions[session.id] = session;
    return (session: session, code: null, message: null);
  }

  JoinResult _fail(String code, String message) =>
      (session: null, code: code, message: message);
}
