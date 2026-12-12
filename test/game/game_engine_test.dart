import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:daleel/features/game/domain/entities/game_player.dart';
import 'package:daleel/features/game/domain/enums/game_enums.dart';
import 'package:daleel/features/game/domain/services/game_engine.dart';

void main() {
  late GameEngine engine;
  late List<GamePlayer> players;
  late List<String> words;

  setUp(() {
    engine = GameEngine(random: RandomForTests(7));
    players = const [
      GamePlayer(
        id: 'r-spy',
        nickname: 'Red Spy',
        team: Team.red,
        role: PlayerRole.spymaster,
      ),
      GamePlayer(
        id: 'r-op',
        nickname: 'Red Operative',
        team: Team.red,
        role: PlayerRole.operative,
      ),
      GamePlayer(
        id: 'b-spy',
        nickname: 'Blue Spy',
        team: Team.blue,
        role: PlayerRole.spymaster,
      ),
      GamePlayer(
        id: 'b-op',
        nickname: 'Blue Operative',
        team: Team.blue,
        role: PlayerRole.operative,
      ),
    ];
    words = List<String>.generate(100, (index) => 'Word$index');
  });

  test('creates a 25-card board with the correct 9/8/7/1 distribution', () {
    final state = engine.startGame(players: players, words: words);
    expect(state.cards, hasLength(25));
    expect(state.cards.map((card) => card.word).toSet(), hasLength(25));
    expect(
      state.cards.where((card) => card.color == CardColor.neutral),
      hasLength(7),
    );
    expect(
      state.cards.where((card) => card.color == CardColor.assassin),
      hasLength(1),
    );
    final red = state.cards.where((card) => card.color == CardColor.red).length;
    final blue = state.cards
        .where((card) => card.color == CardColor.blue)
        .length;
    expect([red, blue].toSet(), {8, 9});
  });

  test(
    'timer deadline is created for timed matches and omitted for no-timer',
    () {
      final timed = engine.startGame(
        players: players,
        words: words,
        turnDurationSeconds: 30,
      );
      expect(timed.turnDurationSeconds, 30);
      expect(timed.turnDeadlineEpochMs, isNotNull);
      final untimed = engine.startGame(
        players: players,
        words: words,
        turnDurationSeconds: 0,
      );
      expect(untimed.turnDurationSeconds, 0);
      expect(untimed.turnDeadlineEpochMs, isNull);
      expect(
        () => engine.startGame(
          players: players,
          words: words,
          turnDurationSeconds: 17,
        ),
        throwsA(isA<GameRuleException>()),
      );
    },
  );

  test('clue submission does not reset the authoritative turn deadline', () {
    final state = engine.startGame(
      players: players,
      words: words,
      turnDurationSeconds: 45,
    );
    final activeSpy = state.players.singleWhere(
      (p) => p.team == state.currentTeam && p.role == PlayerRole.spymaster,
    );
    final deadline = state.turnDeadlineEpochMs;
    final afterClue = engine.submitClue(
      state: state,
      playerId: activeSpy.id,
      clue: 'Galaxy',
      number: 2,
    );
    expect(afterClue.turnDeadlineEpochMs, deadline);
  });

  test(
    'expired turn passes once and creates a new deadline for the next team',
    () {
      final state = engine.startGame(
        players: players,
        words: words,
        turnDurationSeconds: 30,
      );
      final expired = state.copyWith(
        turnDeadlineEpochMs: DateTime.now().millisecondsSinceEpoch - 1,
      );
      final next = engine.timeoutTurn(expired);
      expect(next.turnNumber, state.turnNumber + 1);
      expect(next.currentTeam, state.currentTeam.opponent);
      expect(next.lastAction, 'turn_timeout');
      expect(next.turnDeadlineEpochMs, isNotNull);
      expect(() => engine.timeoutTurn(next), throwsA(isA<GameRuleException>()));
    },
  );

  test('rejects invalid team setup and insufficient word pools', () {
    expect(
      () => engine.startGame(players: players.take(3).toList(), words: words),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => engine.startGame(players: players, words: words.take(24).toList()),
      throwsA(isA<GameRuleException>()),
    );
  });

  test('rejects players without a team or role and duplicate player ids', () {
    final unassigned = [
      ...players,
      const GamePlayer(id: 'extra', nickname: 'Extra'),
    ];
    expect(
      () => engine.startGame(players: unassigned, words: words),
      throwsA(isA<GameRuleException>()),
    );
    final duplicate = [
      ...players,
      const GamePlayer(
        id: 'r-op',
        nickname: 'Duplicate',
        team: Team.red,
        role: PlayerRole.operative,
      ),
    ];
    expect(
      () => engine.startGame(players: duplicate, words: words),
      throwsA(isA<GameRuleException>()),
    );
  });

  test('only Spymaster of the active team may submit a one-word clue', () {
    final state = engine.startGame(players: players, words: words);
    final activeSpy = state.players.singleWhere(
      (p) => p.team == state.currentTeam && p.role == PlayerRole.spymaster,
    );
    final otherSpy = state.players.singleWhere(
      (p) => p.team != state.currentTeam && p.role == PlayerRole.spymaster,
    );
    expect(
      () => engine.submitClue(
        state: state,
        playerId: otherSpy.id,
        clue: 'Galaxy',
        number: 2,
      ),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => engine.submitClue(
        state: state,
        playerId: activeSpy.id,
        clue: 'two words',
        number: 2,
      ),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => engine.submitClue(
        state: state,
        playerId: activeSpy.id,
        clue: 'Galaxy',
        number: 0,
      ),
      throwsA(isA<GameRuleException>()),
    );
    final updated = engine.submitClue(
      state: state,
      playerId: activeSpy.id,
      clue: 'Galaxy',
      number: 2,
    );
    expect(updated.clue?.word, 'Galaxy');
    expect(updated.guessesRemaining, 3);
  });

  test('operative sees no unrevealed key colors in public serialization', () {
    final state = engine.startGame(players: players, words: words);
    final publicWire = state.toWire(revealSecrets: false);
    final cards = publicWire['cards']! as List<dynamic>;
    expect(
      cards.every(
        (card) => !(card as Map<String, Object?>).containsKey('color'),
      ),
      isTrue,
    );
    final spyWire = state.toWire(revealSecrets: true);
    final spyCards = spyWire['cards']! as List<dynamic>;
    expect(
      spyCards.every(
        (card) => (card as Map<String, Object?>).containsKey('color'),
      ),
      isTrue,
    );
  });

  test(
    'correct operative guess keeps the turn and decrements guess allowance',
    () {
      var state = engine.startGame(players: players, words: words);
      final team = state.currentTeam;
      final spy = state.players.singleWhere(
        (p) => p.team == team && p.role == PlayerRole.spymaster,
      );
      final operative = state.players.singleWhere(
        (p) => p.team == team && p.role == PlayerRole.operative,
      );
      state = engine.submitClue(
        state: state,
        playerId: spy.id,
        clue: 'Galaxy',
        number: 3,
      );
      final card = state.cards.firstWhere(
        (card) =>
            card.color == (team == Team.red ? CardColor.red : CardColor.blue),
      );
      final next = engine.guessCard(
        state: state,
        playerId: operative.id,
        cardId: card.id,
      );
      expect(next.currentTeam, team);
      expect(next.guessesRemaining, 3);
      expect(next.cards.singleWhere((c) => c.id == card.id).isRevealed, isTrue);
    },
  );

  test('neutral or opponent selection ends the turn automatically', () {
    var state = engine.startGame(players: players, words: words);
    final team = state.currentTeam;
    final spy = state.players.singleWhere(
      (p) => p.team == team && p.role == PlayerRole.spymaster,
    );
    final operative = state.players.singleWhere(
      (p) => p.team == team && p.role == PlayerRole.operative,
    );
    state = engine.submitClue(
      state: state,
      playerId: spy.id,
      clue: 'Galaxy',
      number: 2,
    );
    final card = state.cards.firstWhere(
      (card) => card.color == CardColor.neutral,
    );
    final next = engine.guessCard(
      state: state,
      playerId: operative.id,
      cardId: card.id,
    );
    expect(next.currentTeam, team.opponent);
    expect(next.clue, isNull);
    expect(next.guessesRemaining, 0);
  });

  test('a team wins if the opponent reveals its final remaining agent', () {
    var state = engine.startGame(players: players, words: words);
    final activeTeam = state.currentTeam;
    final opposingTeam = activeTeam.opponent;
    final spy = state.players.singleWhere(
      (p) => p.team == activeTeam && p.role == PlayerRole.spymaster,
    );
    final operative = state.players.singleWhere(
      (p) => p.team == activeTeam && p.role == PlayerRole.operative,
    );
    state = engine.submitClue(
      state: state,
      playerId: spy.id,
      clue: 'Galaxy',
      number: 2,
    );
    final targetColor = opposingTeam == Team.red
        ? CardColor.red
        : CardColor.blue;
    final target = state.cards.firstWhere(
      (card) => card.color == targetColor && !card.isRevealed,
    );
    final preparedCards = state.cards
        .map(
          (card) => card.color == targetColor
              ? card.copyWith(isRevealed: true)
              : card,
        )
        .toList();
    preparedCards[state.cards.indexWhere((card) => card.id == target.id)] =
        target;
    final prepared = state.copyWith(cards: List.unmodifiable(preparedCards));
    final ended = engine.guessCard(
      state: prepared,
      playerId: operative.id,
      cardId: target.id,
    );
    expect(ended.winner, opposingTeam);
    expect(
      ended.status,
      opposingTeam == Team.red ? GameStatus.redWon : GameStatus.blueWon,
    );
  });

  test(
    'assassin selection immediately awards the match to the opposing team',
    () {
      var state = engine.startGame(players: players, words: words);
      final team = state.currentTeam;
      final spy = state.players.singleWhere(
        (p) => p.team == team && p.role == PlayerRole.spymaster,
      );
      final operative = state.players.singleWhere(
        (p) => p.team == team && p.role == PlayerRole.operative,
      );
      state = engine.submitClue(
        state: state,
        playerId: spy.id,
        clue: 'Galaxy',
        number: 1,
      );
      final assassin = state.cards.singleWhere(
        (card) => card.color == CardColor.assassin,
      );
      final ended = engine.guessCard(
        state: state,
        playerId: operative.id,
        cardId: assassin.id,
      );
      expect(
        ended.status,
        team == Team.red ? GameStatus.redLost : GameStatus.blueLost,
      );
      expect(ended.winner, team.opponent);
    },
  );

  test('finding every starting-team agent wins the game', () {
    var state = engine.startGame(players: players, words: words);
    final team = state.currentTeam;
    final spy = state.players.singleWhere(
      (p) => p.team == team && p.role == PlayerRole.spymaster,
    );
    final operative = state.players.singleWhere(
      (p) => p.team == team && p.role == PlayerRole.operative,
    );
    state = engine.submitClue(
      state: state,
      playerId: spy.id,
      clue: 'Galaxy',
      number: 9,
    );
    while (state.status == GameStatus.playing) {
      final targetColor = team == Team.red ? CardColor.red : CardColor.blue;
      final card = state.cards.firstWhere(
        (card) => card.color == targetColor && !card.isRevealed,
      );
      state = engine.guessCard(
        state: state,
        playerId: operative.id,
        cardId: card.id,
      );
    }
    expect(state.winner, team);
    expect(
      state.status,
      team == Team.red ? GameStatus.redWon : GameStatus.blueWon,
    );
  });
}

/// Test-only deterministic Random adapter.
class RandomForTests implements Random {
  RandomForTests(int seed) : _delegate = Random(seed);
  final Random _delegate;
  @override
  bool nextBool() => _delegate.nextBool();
  @override
  double nextDouble() => _delegate.nextDouble();
  @override
  int nextInt(int max) => _delegate.nextInt(max);
}
