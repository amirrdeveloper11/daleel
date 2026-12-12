import 'dart:math';

import '../entities/game_card.dart';
import '../entities/game_clue.dart';
import '../entities/game_player.dart';
import '../entities/game_state.dart';
import '../enums/game_enums.dart';

class GameRuleException implements Exception {
  const GameRuleException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Supported turn-timer durations in seconds. `0` disables the timer.
const List<int> allowedTurnDurations = <int>[0, 30, 45, 60, 90, 120];

typedef Clock = DateTime Function();

/// Pure authoritative rules engine. It has no Flutter, Provider, or network dependency.
class GameEngine {
  GameEngine({Random? random, Clock? clock})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  final Random _random;
  final Clock _clock;
  static const int boardSize = 25;

  int _nowMs() => _clock().millisecondsSinceEpoch;

  GameState startGame({
    required List<GamePlayer> players,
    required List<String> words,
    int turnDurationSeconds = 60,
  }) {
    if (!allowedTurnDurations.contains(turnDurationSeconds)) {
      throw const GameRuleException('Unsupported turn timer duration.');
    }
    if (players.length < 4 || players.length > 8) {
      throw const GameRuleException('A game requires between 4 and 8 players.');
    }
    final playerIds = players.map((player) => player.id).toSet();
    if (playerIds.length != players.length ||
        players.any(
          (player) =>
              player.id.isEmpty || player.team == null || player.role == null,
        )) {
      throw const GameRuleException(
        'Every player must have a unique session, team, and role.',
      );
    }
    final uniqueWords = <String>[];
    final seenWords = <String>{};
    for (final rawWord in words) {
      final word = rawWord.trim();
      if (word.isNotEmpty && seenWords.add(word.toLowerCase()))
        uniqueWords.add(word);
    }
    if (uniqueWords.length < boardSize) {
      throw const GameRuleException('At least 25 unique words are required.');
    }
    for (final team in Team.values) {
      final members = players.where((p) => p.team == team).toList();
      if (members.length < 2) {
        throw const GameRuleException('Each team needs at least two players.');
      }
      if (members.where((p) => p.role == PlayerRole.spymaster).length != 1 ||
          members.where((p) => p.role == PlayerRole.operative).isEmpty) {
        throw const GameRuleException(
          'Each team needs exactly one Spymaster and at least one Operative.',
        );
      }
    }

    final matchStartedAt = _nowMs();
    final startingTeam = _random.nextBool() ? Team.red : Team.blue;
    final shuffledWords = uniqueWords..shuffle(_random);
    final colors = <CardColor>[
      ...List.filled(
        startingTeam == Team.red ? 9 : 8,
        startingTeam == Team.red ? CardColor.red : CardColor.blue,
      ),
      ...List.filled(
        startingTeam == Team.red ? 8 : 9,
        startingTeam == Team.red ? CardColor.blue : CardColor.red,
      ),
      ...List.filled(7, CardColor.neutral),
      CardColor.assassin,
    ]..shuffle(_random);

    final cards = List<GameCard>.generate(
      boardSize,
      (index) => GameCard(
        id: 'card_${index + 1}',
        word: shuffledWords[index],
        color: colors[index],
      ),
      growable: false,
    );

    return GameState(
      players: List.unmodifiable(players),
      cards: List.unmodifiable(cards),
      startingTeam: startingTeam,
      currentTeam: startingTeam,
      status: GameStatus.playing,
      lastAction: 'game_started',
      turnDurationSeconds: turnDurationSeconds,
      turnDeadlineEpochMs: turnDurationSeconds > 0
          ? matchStartedAt + turnDurationSeconds * 1000
          : null,
      matchStartedAtEpochMs: matchStartedAt,
    );
  }

  GameState submitClue({
    required GameState state,
    required String playerId,
    required String clue,
    required int number,
  }) {
    _ensurePlaying(state);
    _ensureTurnLive(state);
    if (state.clue != null) {
      throw const GameRuleException(
        'A clue has already been submitted this turn.',
      );
    }
    final player = _player(state, playerId);
    if (player.team != state.currentTeam ||
        player.role != PlayerRole.spymaster) {
      throw const GameRuleException(
        'Only the current team Spymaster can give a clue.',
      );
    }
    final normalized = clue.trim();
    if (normalized.isEmpty ||
        normalized.length > 28 ||
        RegExp(r'\s').hasMatch(normalized)) {
      throw const GameRuleException(
        'Clues must be a single word (up to 28 characters).',
      );
    }
    if (number < 1 || number > 9) {
      throw const GameRuleException('Clue number must be between 1 and 9.');
    }
    final clueFolded = normalized.toLowerCase();
    if (state.cards.any((card) => card.word.toLowerCase() == clueFolded)) {
      throw const GameRuleException(
        'A clue cannot be one of the words on the board.',
      );
    }
    return state.copyWith(
      clue: GameClue(word: normalized, number: number, givenBy: playerId),
      guessesRemaining: number + 1,
      clearLastReveal: true,
      lastAction: 'clue_submitted',
    );
  }

  GameState guessCard({
    required GameState state,
    required String playerId,
    required String cardId,
  }) {
    _ensurePlaying(state);
    _ensureTurnLive(state);
    final clue = state.clue;
    if (clue == null)
      throw const GameRuleException('Wait for your Spymaster to give a clue.');
    final player = _player(state, playerId);
    if (player.team != state.currentTeam ||
        player.role != PlayerRole.operative) {
      throw const GameRuleException(
        'Only current-team Operatives can select cards.',
      );
    }
    if (state.guessesRemaining <= 0) {
      throw const GameRuleException('No guesses remain this turn.');
    }
    final index = state.cards.indexWhere((card) => card.id == cardId);
    if (index < 0) throw const GameRuleException('That card does not exist.');
    final selected = state.cards[index];
    if (selected.isRevealed)
      throw const GameRuleException('That card has already been revealed.');

    final updatedCards = List<GameCard>.of(state.cards);
    updatedCards[index] = selected.copyWith(isRevealed: true);

    if (selected.color == CardColor.assassin) {
      final losingTeam = state.currentTeam;
      return state.copyWith(
        cards: List.unmodifiable(updatedCards),
        status: losingTeam == Team.red
            ? GameStatus.redLost
            : GameStatus.blueLost,
        winner: losingTeam.opponent,
        clearClue: true,
        guessesRemaining: 0,
        clearTurnDeadline: true,
        lastSelectedCardId: cardId,
        lastRevealColor: selected.color,
        lastGuessTeam: state.currentTeam,
        lastAction: 'assassin_selected',
      );
    }

    final updated = state.copyWith(
      cards: List.unmodifiable(updatedCards),
      guessesRemaining: state.guessesRemaining - 1,
      lastSelectedCardId: cardId,
      lastRevealColor: selected.color,
      lastGuessTeam: state.currentTeam,
      lastAction: 'card_revealed_${selected.color.name}',
    );

    final winningTeam = Team.values
        .where((team) => updated.remainingAgents(team) == 0)
        .firstOrNull;
    if (winningTeam != null) {
      return updated.copyWith(
        status: winningTeam == Team.red
            ? GameStatus.redWon
            : GameStatus.blueWon,
        winner: winningTeam,
        clearClue: true,
        guessesRemaining: 0,
        clearTurnDeadline: true,
        lastAction: 'all_agents_found',
      );
    }

    if (selected.color !=
            (state.currentTeam == Team.red ? CardColor.red : CardColor.blue) ||
        updated.guessesRemaining == 0) {
      return _switchTurn(updated, 'turn_ended', keepReveal: true);
    }

    return updated;
  }

  GameState endTurn({required GameState state, required String playerId}) {
    _ensurePlaying(state);
    _ensureTurnLive(state);
    if (state.clue == null)
      throw const GameRuleException('There is no active clue to end.');
    final player = _player(state, playerId);
    if (player.team != state.currentTeam ||
        player.role != PlayerRole.operative) {
      throw const GameRuleException(
        'Only current-team Operatives can end the turn.',
      );
    }
    return _switchTurn(state, 'turn_ended');
  }

  GameState timeoutTurn(GameState state) {
    _ensurePlaying(state);
    if (state.turnDurationSeconds <= 0 || state.turnDeadlineEpochMs == null) {
      throw const GameRuleException('The turn timer is disabled.');
    }
    if (_nowMs() < state.turnDeadlineEpochMs!) {
      throw const GameRuleException('The turn has not expired.');
    }
    return _switchTurn(state, 'turn_timeout');
  }

  GameState _switchTurn(
    GameState state,
    String action, {
    bool keepReveal = false,
  }) => state.copyWith(
    currentTeam: state.currentTeam.opponent,
    clearLastReveal: !keepReveal,
    turnDeadlineEpochMs: state.turnDurationSeconds > 0
        ? _nowMs() + state.turnDurationSeconds * 1000
        : null,
    clearTurnDeadline: state.turnDurationSeconds <= 0,
    clearClue: true,
    guessesRemaining: 0,
    turnNumber: state.turnNumber + 1,
    lastAction: action,
  );

  GamePlayer _player(GameState state, String id) {
    for (final player in state.players) {
      if (player.id == id) return player;
    }
    throw const GameRuleException('Player session is not part of this match.');
  }

  /// Rejects player actions that arrive after the authoritative deadline.
  void _ensureTurnLive(GameState state) {
    final deadline = state.turnDeadlineEpochMs;
    if (state.turnDurationSeconds > 0 &&
        deadline != null &&
        _nowMs() >= deadline) {
      throw const GameRuleException('The turn timer has expired.');
    }
  }

  void _ensurePlaying(GameState state) {
    if (state.status != GameStatus.playing) {
      throw const GameRuleException('The match is not currently active.');
    }
  }
}
