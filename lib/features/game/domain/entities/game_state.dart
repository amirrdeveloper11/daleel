import '../enums/game_enums.dart';
import 'game_card.dart';
import 'game_clue.dart';
import 'game_player.dart';

class GameState {
  const GameState({
    required this.players,
    required this.cards,
    required this.startingTeam,
    required this.currentTeam,
    required this.status,
    this.clue,
    this.guessesRemaining = 0,
    this.turnNumber = 1,
    this.winner,
    this.lastAction,
    this.turnDurationSeconds = 60,
    this.turnDeadlineEpochMs,
    this.lastSelectedCardId,
    this.matchStartedAtEpochMs,
    this.lastRevealColor,
    this.lastGuessTeam,
  });

  final List<GamePlayer> players;
  final List<GameCard> cards;
  final Team startingTeam;
  final Team currentTeam;
  final GameStatus status;
  final GameClue? clue;
  final int guessesRemaining;
  final int turnNumber;
  final Team? winner;
  final String? lastAction;
  final int turnDurationSeconds;
  final int? turnDeadlineEpochMs;
  final String? lastSelectedCardId;
  final int? matchStartedAtEpochMs;

  /// Colour of the card revealed by the most recent guess, and the team that
  /// made it. Both are null after any action that is not a guess. They let
  /// clients choose the right sound even when the guess also ended the turn.
  final CardColor? lastRevealColor;
  final Team? lastGuessTeam;

  GameState copyWith({
    List<GamePlayer>? players,
    List<GameCard>? cards,
    Team? currentTeam,
    GameStatus? status,
    GameClue? clue,
    bool clearClue = false,
    int? guessesRemaining,
    int? turnNumber,
    Team? winner,
    bool clearWinner = false,
    String? lastAction,
    int? turnDurationSeconds,
    int? turnDeadlineEpochMs,
    bool clearTurnDeadline = false,
    String? lastSelectedCardId,
    int? matchStartedAtEpochMs,
    CardColor? lastRevealColor,
    Team? lastGuessTeam,
    bool clearLastReveal = false,
  }) => GameState(
    players: players ?? this.players,
    cards: cards ?? this.cards,
    startingTeam: startingTeam,
    currentTeam: currentTeam ?? this.currentTeam,
    status: status ?? this.status,
    clue: clearClue ? null : clue ?? this.clue,
    guessesRemaining: guessesRemaining ?? this.guessesRemaining,
    turnNumber: turnNumber ?? this.turnNumber,
    winner: clearWinner ? null : winner ?? this.winner,
    lastAction: lastAction ?? this.lastAction,
    turnDurationSeconds: turnDurationSeconds ?? this.turnDurationSeconds,
    turnDeadlineEpochMs: clearTurnDeadline
        ? null
        : turnDeadlineEpochMs ?? this.turnDeadlineEpochMs,
    lastSelectedCardId: lastSelectedCardId ?? this.lastSelectedCardId,
    matchStartedAtEpochMs: matchStartedAtEpochMs ?? this.matchStartedAtEpochMs,
    lastRevealColor: clearLastReveal
        ? null
        : lastRevealColor ?? this.lastRevealColor,
    lastGuessTeam: clearLastReveal ? null : lastGuessTeam ?? this.lastGuessTeam,
  );

  int remainingAgents(Team team) => cards
      .where(
        (card) =>
            (team == Team.red
                ? card.color == CardColor.red
                : card.color == CardColor.blue) &&
            !card.isRevealed,
      )
      .length;

  int revealedAgents(Team team) => cards
      .where(
        (card) =>
            (team == Team.red
                ? card.color == CardColor.red
                : card.color == CardColor.blue) &&
            card.isRevealed,
      )
      .length;

  Map<String, Object?> toWire({required bool revealSecrets}) => {
    'status': status.name,
    'startingTeam': startingTeam.name,
    'currentTeam': currentTeam.name,
    'turnNumber': turnNumber,
    'turnDurationSeconds': turnDurationSeconds,
    'turnDeadlineEpochMs': turnDeadlineEpochMs,
    'lastSelectedCardId': lastSelectedCardId,
    'matchStartedAtEpochMs': matchStartedAtEpochMs,
    'guessesRemaining': guessesRemaining,
    'clue': clue?.toJson(),
    'winner': winner?.name,
    'lastAction': lastAction,
    'lastRevealColor': lastRevealColor?.wireValue,
    'lastGuessTeam': lastGuessTeam?.wireValue,
    'players': players
        .map(
          (player) => {
            'id': player.id,
            'nickname': player.nickname,
            'team': player.team?.name,
            'role': player.role?.name,
            'connected': player.isConnected,
            'host': player.isHost,
          },
        )
        .toList(growable: false),
    'cards': cards
        .map((card) => card.toWire(revealSecret: revealSecrets))
        .toList(growable: false),
    'score': {
      'red': revealedAgents(Team.red),
      'blue': revealedAgents(Team.blue),
    },
  };
}
