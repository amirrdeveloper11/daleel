import 'dart:math';

import 'package:daleel/features/game/domain/entities/game_player.dart';
import 'package:daleel/features/game/domain/enums/game_enums.dart';
import 'package:daleel/features/game/domain/services/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../networking/support/lan_test_peer.dart' show FakeClock;

const _players = [
  GamePlayer(
    id: 'r-spy',
    nickname: 'RS',
    team: Team.red,
    role: PlayerRole.spymaster,
  ),
  GamePlayer(
    id: 'r-op',
    nickname: 'RO',
    team: Team.red,
    role: PlayerRole.operative,
  ),
  GamePlayer(
    id: 'b-spy',
    nickname: 'BS',
    team: Team.blue,
    role: PlayerRole.spymaster,
  ),
  GamePlayer(
    id: 'b-op',
    nickname: 'BO',
    team: Team.blue,
    role: PlayerRole.operative,
  ),
];

void main() {
  late FakeClock clock;
  late GameEngine engine;
  final words = List<String>.generate(60, (i) => 'Word$i');

  setUp(() {
    clock = FakeClock();
    engine = GameEngine(random: Random(3), clock: clock.call);
  });

  String spy(Team t) => t == Team.red ? 'r-spy' : 'b-spy';
  String op(Team t) => t == Team.red ? 'r-op' : 'b-op';

  group('timer durations', () {
    test(
      'every supported duration starts a match with the matching deadline',
      () {
        for (final seconds in allowedTurnDurations) {
          final state = engine.startGame(
            players: _players,
            words: words,
            turnDurationSeconds: seconds,
          );
          expect(state.turnDurationSeconds, seconds);
          expect(
            state.turnDeadlineEpochMs,
            seconds == 0
                ? isNull
                : clock().millisecondsSinceEpoch + seconds * 1000,
            reason: '$seconds s',
          );
        }
      },
    );

    test('unsupported durations are rejected', () {
      for (final bad in [-1, 1, 29, 61, 3600]) {
        expect(
          () => engine.startGame(
            players: _players,
            words: words,
            turnDurationSeconds: bad,
          ),
          throwsA(isA<GameRuleException>()),
          reason: '$bad',
        );
      }
    });
  });

  group('expired turns', () {
    test(
      'a clue, a guess and an end-turn are all rejected after the deadline',
      () {
        final state = engine.startGame(
          players: _players,
          words: words,
          turnDurationSeconds: 30,
        );
        final team = state.currentTeam;
        final withClue = engine.submitClue(
          state: state,
          playerId: spy(team),
          clue: 'hint',
          number: 2,
        );
        clock.advance(const Duration(seconds: 31));
        expect(
          () => engine.submitClue(
            state: state,
            playerId: spy(team),
            clue: 'hint',
            number: 2,
          ),
          throwsA(isA<GameRuleException>()),
        );
        expect(
          () => engine.guessCard(
            state: withClue,
            playerId: op(team),
            cardId: 'card_1',
          ),
          throwsA(isA<GameRuleException>()),
        );
        expect(
          () => engine.endTurn(state: withClue, playerId: op(team)),
          throwsA(isA<GameRuleException>()),
        );
      },
    );

    test(
      'actions are accepted up to the last millisecond before the deadline',
      () {
        final state = engine.startGame(
          players: _players,
          words: words,
          turnDurationSeconds: 30,
        );
        clock.advance(const Duration(milliseconds: 29999));
        expect(
          engine
              .submitClue(
                state: state,
                playerId: spy(state.currentTeam),
                clue: 'hint',
                number: 1,
              )
              .clue,
          isNotNull,
        );
        clock.advance(const Duration(milliseconds: 1));
        expect(
          () => engine.submitClue(
            state: state,
            playerId: spy(state.currentTeam),
            clue: 'hint',
            number: 1,
          ),
          throwsA(isA<GameRuleException>()),
        );
      },
    );

    test(
      'timeoutTurn refuses to fire early and fires exactly once per deadline',
      () {
        final state = engine.startGame(
          players: _players,
          words: words,
          turnDurationSeconds: 45,
        );
        expect(
          () => engine.timeoutTurn(state),
          throwsA(isA<GameRuleException>()),
        );
        clock.advance(const Duration(seconds: 45));
        final next = engine.timeoutTurn(state);
        expect(next.currentTeam, state.currentTeam.opponent);
        expect(next.turnNumber, 2);
        expect(
          next.turnDeadlineEpochMs,
          clock().millisecondsSinceEpoch + 45000,
        );
        expect(
          () => engine.timeoutTurn(next),
          throwsA(isA<GameRuleException>()),
          reason: 'new deadline is in the future',
        );
      },
    );

    test('a finished match has no deadline and cannot time out', () {
      var state = engine.startGame(
        players: _players,
        words: words,
        turnDurationSeconds: 30,
      );
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 1,
      );
      final assassin = state.cards.firstWhere(
        (c) => c.color == CardColor.assassin,
      );
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: assassin.id,
      );
      expect(state.turnDeadlineEpochMs, isNull);
      clock.advance(const Duration(minutes: 10));
      expect(
        () => engine.timeoutTurn(state),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('no-timer matches ignore elapsed time entirely', () {
      final state = engine.startGame(
        players: _players,
        words: words,
        turnDurationSeconds: 0,
      );
      clock.advance(const Duration(days: 2));
      expect(
        engine
            .submitClue(
              state: state,
              playerId: spy(state.currentTeam),
              clue: 'x',
              number: 1,
            )
            .clue,
        isNotNull,
      );
      expect(
        () => engine.timeoutTurn(state),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('reveal tracking used for sound effects', () {
    test('a wrong guess that ends the turn still reports the revealed colour and guessing team', () {
      var state = engine.startGame(players: _players, words: words);
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 2,
      );
      final enemy = state.cards.firstWhere(
        (c) => c.color == (team == Team.red ? CardColor.blue : CardColor.red),
      );
      final after = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: enemy.id,
      );
      expect(after.lastAction, 'turn_ended');
      expect(after.lastRevealColor, enemy.color);
      expect(after.lastGuessTeam, team);
      expect(after.currentTeam, team.opponent);
    });

    test('a correct guess keeps the turn and reports a friendly reveal', () {
      var state = engine.startGame(players: _players, words: words);
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 2,
      );
      final own = state.cards.firstWhere(
        (c) => c.color == (team == Team.red ? CardColor.red : CardColor.blue),
      );
      final after = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: own.id,
      );
      expect(after.currentTeam, team);
      expect(after.lastRevealColor, own.color);
      expect(after.lastGuessTeam, team);
    });

    test('non-guess transitions clear the reveal markers', () {
      var state = engine.startGame(players: _players, words: words);
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 2,
      );
      final neutral = state.cards.firstWhere(
        (c) => c.color == CardColor.neutral,
      );
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: neutral.id,
      );
      expect(state.lastRevealColor, CardColor.neutral);
      final next = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(next),
        clue: 'y',
        number: 1,
      );
      expect(state.lastRevealColor, isNull);
      expect(state.lastGuessTeam, isNull);
      state = engine.endTurn(state: state, playerId: op(next));
      expect(state.lastRevealColor, isNull);
    });

    test('wire format exposes the reveal markers', () {
      var state = engine.startGame(players: _players, words: words);
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 1,
      );
      final neutral = state.cards.firstWhere(
        (c) => c.color == CardColor.neutral,
      );
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: neutral.id,
      );
      final wire = state.toWire(revealSecrets: false);
      expect(wire['lastRevealColor'], 'neutral');
      expect(wire['lastGuessTeam'], team.name);
    });
  });

  group('rematch and reset', () {
    test('a fresh startGame never carries over clue, winner, reveal data or old deadlines', () {
      var state = engine.startGame(
        players: _players,
        words: words,
        turnDurationSeconds: 60,
      );
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 1,
      );
      final assassin = state.cards.firstWhere(
        (c) => c.color == CardColor.assassin,
      );
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: assassin.id,
      );
      expect(state.status, isNot(GameStatus.playing));
      clock.advance(const Duration(minutes: 3));
      final rematch = engine.startGame(
        players: _players,
        words: words,
        turnDurationSeconds: 60,
      );
      expect(rematch.status, GameStatus.playing);
      expect(rematch.winner, isNull);
      expect(rematch.clue, isNull);
      expect(rematch.turnNumber, 1);
      expect(rematch.lastRevealColor, isNull);
      expect(rematch.cards.every((c) => !c.isRevealed), isTrue);
      expect(
        rematch.turnDeadlineEpochMs,
        clock().millisecondsSinceEpoch + 60000,
      );
    });
  });

  group('rules', () {
    test('clue validation: one word, length, number range, no board words', () {
      final state = engine.startGame(players: _players, words: words);
      final s = spy(state.currentTeam);
      for (final bad in [
        '',
        '  ',
        'two words',
        'x' * 29,
        state.cards.first.word,
        state.cards.first.word.toUpperCase(),
      ]) {
        expect(
          () => engine.submitClue(
            state: state,
            playerId: s,
            clue: bad,
            number: 1,
          ),
          throwsA(isA<GameRuleException>()),
          reason: bad,
        );
      }
      for (final n in [0, 10, -3]) {
        expect(
          () => engine.submitClue(
            state: state,
            playerId: s,
            clue: 'fine',
            number: n,
          ),
          throwsA(isA<GameRuleException>()),
          reason: '$n',
        );
      }
      expect(
        engine
            .submitClue(state: state, playerId: s, clue: 'دليل', number: 9)
            .guessesRemaining,
        10,
      );
    });

    test('the allowance of guesses is the clue number plus one', () {
      var state = engine.startGame(players: _players, words: words);
      final team = state.currentTeam;
      state = engine.submitClue(
        state: state,
        playerId: spy(team),
        clue: 'x',
        number: 1,
      );
      expect(state.guessesRemaining, 2);
      final own = state.cards
          .where(
            (c) =>
                c.color == (team == Team.red ? CardColor.red : CardColor.blue),
          )
          .toList();
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: own[0].id,
      );
      expect(state.currentTeam, team);
      state = engine.guessCard(
        state: state,
        playerId: op(team),
        cardId: own[1].id,
      );
      expect(state.currentTeam, team.opponent, reason: 'allowance exhausted');
    });

    test('unknown or foreign player ids are rejected', () {
      final state = engine.startGame(players: _players, words: words);
      expect(
        () => engine.submitClue(
          state: state,
          playerId: 'ghost',
          clue: 'x',
          number: 1,
        ),
        throwsA(isA<GameRuleException>()),
      );
    });
  });
}
