import '../../../../game/domain/entities/game_state.dart';
import '../../../../game/domain/enums/game_enums.dart';
import '../../../../game/domain/services/game_engine.dart';
import '../../protocol/lan_protocol.dart';
import 'lan_session.dart';

/// Authoritative room model: players, lobby settings and the running match.
///
/// It owns no sockets or timers. Every method validates permissions and rules
/// and throws [GameRuleException] when an action must be rejected, which keeps
/// all game authority testable without any networking.
class LanRoom {
  LanRoom({
    required this.roomCode,
    required this.inviteToken,
    required this.languageCode,
    required this.words,
    required GameEngine engine,
    required Clock clock,
  }) : _engine = engine,
       _clock = clock;

  final String roomCode;
  final String inviteToken;
  final String languageCode;
  final List<String> words;
  final GameEngine _engine;
  final Clock _clock;

  final Map<String, LanSession> sessions = <String, LanSession>{};
  GameState? game;
  bool locked = false;
  int turnDurationSeconds = 60;

  LanSession? get host => sessions.values.where((s) => s.isHost).firstOrNull;
  bool get isFull => sessions.length >= LanLimits.maxPlayers;
  int get _nowMs => _clock().millisecondsSinceEpoch;

  // ------------------------------------------------------------------- lobby

  void selectTeam(LanSession session, Map<String, dynamic> payload) {
    final team = TeamX.fromWire(payload['team']);
    if (team == null || game != null || locked) {
      throw const GameRuleException('Invalid team selection.');
    }
    if (session.team != team) session.role = null;
    session.team = team;
  }

  void selectRole(LanSession session, Map<String, dynamic> payload) {
    final role = PlayerRoleX.fromWire(payload['role']);
    if (role == null || game != null || locked) {
      throw const GameRuleException('Invalid role selection.');
    }
    if (session.team == null) {
      throw const GameRuleException('Choose a team first.');
    }
    // The event loop is single-threaded, so this check-then-set is atomic:
    // simultaneous Spymaster requests are resolved strictly in arrival order.
    final taken = sessions.values.any(
      (p) => p.id != session.id && p.team == session.team && p.role == role,
    );
    if (role == PlayerRole.spymaster && taken) {
      throw const GameRuleException('This team already has a Spymaster.');
    }
    session.role = role;
  }

  void configureTimer(LanSession session, Map<String, dynamic> payload) {
    requireHost(session);
    if (game != null || locked) {
      throw const GameRuleException(
        'Timer can only be configured before the match.',
      );
    }
    final seconds = asInt(payload['seconds']);
    if (seconds == null || !allowedTurnDurations.contains(seconds)) {
      throw const GameRuleException('Invalid turn timer duration.');
    }
    turnDurationSeconds = seconds;
  }

  void setLocked(LanSession session, Map<String, dynamic> payload) {
    requireHost(session);
    locked = payload['locked'] == true;
  }

  /// Removes a non-host player from the lobby and returns them so the caller
  /// can notify and disconnect their socket.
  LanSession removePlayer(LanSession session, Map<String, dynamic> payload) {
    requireHost(session);
    if (game != null) {
      throw const GameRuleException(
        'Players cannot be removed after the match starts.',
      );
    }
    final target = sessions[payload['playerId']?.toString()];
    if (target == null || target.isHost) {
      throw const GameRuleException('Player cannot be removed.');
    }
    sessions.remove(target.id);
    target.cancelTimers();
    return target;
  }

  // ------------------------------------------------------------------- match

  void startGame(LanSession session) {
    requireHost(session);
    if (game != null)
      throw const GameRuleException('A game is already active.');
    if (sessions.values.any((player) => !player.isConnected)) {
      throw const GameRuleException(
        'All lobby players must be connected before the match starts.',
      );
    }
    game = _engine.startGame(
      players: sessions.values.map((p) => p.toGamePlayer()).toList(),
      words: words,
      turnDurationSeconds: turnDurationSeconds,
    );
    locked = true;
  }

  void submitClue(LanSession session, Map<String, dynamic> payload) {
    game = _engine.submitClue(
      state: _requireGame(),
      playerId: session.id,
      clue: payload['clue']?.toString() ?? '',
      number: asInt(payload['number']) ?? 0,
    );
  }

  void guessCard(LanSession session, Map<String, dynamic> payload) {
    game = _engine.guessCard(
      state: _requireGame(),
      playerId: session.id,
      cardId: payload['cardId']?.toString() ?? '',
    );
  }

  void endTurn(LanSession session) {
    game = _engine.endTurn(state: _requireGame(), playerId: session.id);
  }

  /// Returns the disconnected players that must be dropped from the new lobby.
  List<LanSession> replay(LanSession session) {
    requireHost(session);
    final current = game;
    if (current == null || current.status == GameStatus.playing) {
      throw const GameRuleException(
        'Replay is available after the match ends.',
      );
    }
    game = null;
    locked = false;
    for (final player in sessions.values) {
      player.team = null;
      player.role = null;
    }
    return sessions.values
        .where((p) => !p.isConnected && !p.isHost)
        .toList(growable: false);
  }

  /// Applies the authoritative timeout when the deadline has passed.
  /// Returns true when the turn was switched.
  bool expireTurnIfNeeded() {
    final current = game;
    final deadline = current?.turnDeadlineEpochMs;
    if (current == null ||
        current.status != GameStatus.playing ||
        current.turnDurationSeconds <= 0 ||
        deadline == null ||
        _nowMs < deadline) {
      return false;
    }
    game = _engine.timeoutTurn(current);
    return true;
  }

  /// Applies a timeout for exactly [turn]/[deadline]; ignores stale callbacks.
  bool timeoutIfCurrent(int turn, int deadline) {
    final current = game;
    if (current == null ||
        current.status != GameStatus.playing ||
        current.turnNumber != turn ||
        current.turnDeadlineEpochMs != deadline) {
      return false;
    }
    game = _engine.timeoutTurn(current);
    return true;
  }

  GameState _requireGame() =>
      game ?? (throw const GameRuleException('The game has not started.'));

  static void requireHost(LanSession session) {
    if (!session.isHost) {
      throw const GameRuleException('Only the host can perform this action.');
    }
  }

  static int? asInt(Object? value) =>
      value is num && value.isFinite && value == value.truncate()
      ? value.toInt()
      : null;
}
