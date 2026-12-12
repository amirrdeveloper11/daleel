/// Wire-level constants shared by the LAN server and client.
class LanMessage {
  const LanMessage._();
  static const join = 'join';
  static const joined = 'joined';
  static const roomState = 'room_state';
  static const ack = 'ack';
  static const error = 'error';
  static const actionError = 'action_error';
  static const playerLeft = 'player_left';
  static const hostStatus = 'host_status';
  static const roomClosed = 'room_closed';
  static const removed = 'removed';
  static const pong = 'pong';
}

class LanAction {
  const LanAction._();
  static const selectTeam = 'select_team';
  static const selectRole = 'select_role';
  static const configureTimer = 'configure_timer';
  static const lockRoom = 'lock_room';
  static const removePlayer = 'remove_player';
  static const startGame = 'start_game';
  static const submitClue = 'submit_clue';
  static const guessCard = 'guess_card';
  static const endTurn = 'end_turn';
  static const replay = 'replay';
  static const leaveRoom = 'leave_room';
  static const ping = 'ping';

  /// Actions that mutate the running match and are subject to the turn timer.
  static const gameplay = {submitClue, guessCard, endTurn};
}

class LanErrorCode {
  const LanErrorCode._();
  static const invalidMessage = 'invalid_message';
  static const invalidJson = 'invalid_json';
  static const invalidRequest = 'invalid_request';
  static const joinRequired = 'join_required';
  static const wrongRoom = 'wrong_room';
  static const invalidInvitation = 'invalid_invitation';
  static const sessionExpired = 'session_expired';
  static const roomLocked = 'room_locked';
  static const roomFull = 'room_full';
  static const invalidNickname = 'invalid_nickname';
  static const nicknameTaken = 'nickname_taken';
  static const unauthorized = 'unauthorized';
  static const rateLimited = 'rate_limited';
  static const ruleRejected = 'rule_rejected';
  static const invalidAction = 'invalid_action';
}

class LanLimits {
  const LanLimits._();
  static const maxPlayers = 8;
  static const maxMessageBytes = 8192;
  static const maxRequestIdLength = 80;
  static const maxMessagesPerMinute = 40;
  static const maxTrackedRequestIds = 256;
  static const maxPendingSockets = 16;
  static const maxFailedJoinsPerSocket = 5;
  static const maxFailedJoinsPerAddress = 20;
  static const failedJoinWindow = Duration(minutes: 1);
  static const authTimeout = Duration(seconds: 10);
  static const heartbeatInterval = Duration(seconds: 10);
  static const sessionLifetime = Duration(hours: 24);
}
