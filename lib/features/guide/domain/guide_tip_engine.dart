/// Public, non-secret facts the guide may look at. It deliberately has no
/// field for card colours, other players' hidden information or the board, so
/// it is structurally unable to leak anything competitive.
class GuideContext {
  const GuideContext({
    this.inGame = false,
    this.gameOver = false,
    this.isHost = false,
    this.hasTeam = false,
    this.hasRole = false,
    this.isSpymaster = false,
    this.isMyTurn = false,
    this.clueGiven = false,
    this.timerEnabled = false,
    this.secondsLeft,
    this.connectedPlayers = 1,
    this.lobbyReady = false,
    this.hasDisconnectedPlayers = false,
  });

  final bool inGame;
  final bool gameOver;
  final bool isHost;
  final bool hasTeam;
  final bool hasRole;
  final bool isSpymaster;
  final bool isMyTurn;
  final bool clueGiven;
  final bool timerEnabled;
  final int? secondsLeft;
  final int connectedPlayers;

  /// True when every rule for starting is met (public lobby information only).
  final bool lobbyReady;
  final bool hasDisconnectedPlayers;
}

/// Deterministic rule table: the same context always yields the same tip.
/// Returns a localization key; the UI renders it. Nothing here is a model or
/// a network call.
class GuideTipEngine {
  const GuideTipEngine._();

  static String tipKey(GuideContext c) {
    if (c.gameOver) return 'guide_game_over';
    if (c.inGame) return _gameTip(c);
    return _lobbyTip(c);
  }

  static String _lobbyTip(GuideContext c) {
    if (!c.hasTeam) return 'guide_lobby_pick_team';
    if (!c.hasRole) return 'guide_lobby_pick_role';
    if (c.hasDisconnectedPlayers) return 'guide_lobby_reconnect';
    if (c.isHost) {
      if (c.connectedPlayers < 4) return 'guide_lobby_need_players';
      return c.lobbyReady ? 'guide_lobby_ready_host' : 'guide_lobby_fix_teams';
    }
    return 'guide_lobby_wait_host';
  }

  static String _gameTip(GuideContext c) {
    if (c.timerEnabled && c.isMyTurn && (c.secondsLeft ?? 99) <= 10) {
      return 'guide_game_timer_low';
    }
    if (c.isSpymaster) {
      if (!c.isMyTurn) return 'guide_game_spy_wait';
      return c.clueGiven ? 'guide_game_spy_watch' : 'guide_game_spy_clue';
    }
    if (!c.isMyTurn) return 'guide_game_op_opponent';
    return c.clueGiven ? 'guide_game_op_guess' : 'guide_game_op_wait_clue';
  }
}
