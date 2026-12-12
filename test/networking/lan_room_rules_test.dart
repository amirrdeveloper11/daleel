import 'dart:math';

import 'package:daleel/features/game/domain/enums/game_enums.dart';
import 'package:daleel/features/game/domain/services/game_engine.dart';
import 'package:daleel/features/rooms/data/protocol/lan_protocol.dart';
import 'package:daleel/features/rooms/data/services/server/lan_room.dart';
import 'package:daleel/features/rooms/data/services/server/lan_session.dart';
import 'package:daleel/features/rooms/data/services/server/request_guard.dart';
import 'package:daleel/features/rooms/data/services/server/local_address.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/lan_test_peer.dart' show FakeClock;

/// Pure room-rule tests: no sockets, fully deterministic.
void main() {
  late FakeClock clock;
  late LanRoom room;
  late LanSession host;

  LanSession addGuest(String id, {bool connected = false}) {
    final s = LanSession(
      id: id,
      nickname: id,
      token: 't-$id',
      isHost: false,
      now: clock(),
    );
    room.sessions[id] = s;
    return s;
  }

  setUp(() {
    clock = FakeClock();
    room = LanRoom(
      roomCode: 'ABC234',
      inviteToken: 'invite',
      languageCode: 'en',
      words: List.generate(40, (i) => 'w$i'),
      engine: GameEngine(random: Random(1), clock: clock.call),
      clock: clock.call,
    );
    host = LanSession(
      id: 'host',
      nickname: 'Host',
      token: 't-host',
      isHost: true,
      now: clock(),
    );
    room.sessions['host'] = host;
  });

  test('host-only operations throw for guests and succeed for the host', () {
    final g = addGuest('g1');
    for (final action in <void Function(LanSession)>[
      (s) => room.configureTimer(s, {'seconds': 30}),
      (s) => room.setLocked(s, {'locked': true}),
      (s) => room.removePlayer(s, {'playerId': 'g1'}),
      (s) => room.startGame(s),
      (s) => room.replay(s),
    ]) {
      expect(() => action(g), throwsA(isA<GameRuleException>()));
    }
    room.configureTimer(host, {'seconds': 30});
    expect(room.turnDurationSeconds, 30);
  });

  test('timer configuration accepts only the supported durations', () {
    for (final ok in allowedTurnDurations) {
      room.configureTimer(host, {'seconds': ok});
      expect(room.turnDurationSeconds, ok);
    }
    for (final bad in <Object?>[
      7,
      -30,
      1000,
      '30',
      null,
      30.5,
      double.nan,
      true,
    ]) {
      expect(
        () => room.configureTimer(host, {'seconds': bad}),
        throwsA(isA<GameRuleException>()),
        reason: '$bad',
      );
    }
  });

  test(
    'a team can have only one Spymaster, but the same player can re-select it',
    () {
      final a = addGuest('a')..team = Team.red;
      final b = addGuest('b')..team = Team.red;
      room.selectRole(a, {'role': 'spymaster'});
      room.selectRole(a, {'role': 'spymaster'});
      expect(
        () => room.selectRole(b, {'role': 'spymaster'}),
        throwsA(isA<GameRuleException>()),
      );
      room.selectRole(b, {'role': 'operative'});
      b.team = Team.blue;
      room.selectRole(b, {'role': 'spymaster'});
      expect(
        room.sessions.values.where((s) => s.role == PlayerRole.spymaster),
        hasLength(2),
      );
    },
  );

  test('a disconnected player keeps their seat but blocks the start', () {
    final players = <LanSession>[
      host,
      addGuest('a'),
      addGuest('b'),
      addGuest('c'),
    ];
    final teams = [Team.red, Team.red, Team.blue, Team.blue];
    final roles = [
      PlayerRole.spymaster,
      PlayerRole.operative,
      PlayerRole.spymaster,
      PlayerRole.operative,
    ];
    for (var i = 0; i < 4; i++) {
      players[i]
        ..team = teams[i]
        ..role = roles[i];
    }
    expect(
      () => room.startGame(host),
      throwsA(isA<GameRuleException>()),
      reason: 'nobody has a socket',
    );
  });

  test('selection and timer changes are refused once the room is locked', () {
    final a = addGuest('a');
    room.setLocked(host, {'locked': true});
    expect(
      () => room.selectTeam(a, {'team': 'red'}),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => room.configureTimer(host, {'seconds': 30}),
      throwsA(isA<GameRuleException>()),
    );
    room.setLocked(host, {'locked': false});
    room.selectTeam(a, {'team': 'red'});
  });

  test(
    'removePlayer removes only non-host players and cancels their timers',
    () {
      final a = addGuest('a');
      expect(room.removePlayer(host, {'playerId': 'a'}), same(a));
      expect(room.sessions.containsKey('a'), isFalse);
      expect(
        () => room.removePlayer(host, {'playerId': 'host'}),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => room.removePlayer(host, {'playerId': 'nobody'}),
        throwsA(isA<GameRuleException>()),
      );
    },
  );

  test('room capacity is eight', () {
    for (var i = 0; i < 7; i++) {
      addGuest('p$i');
    }
    expect(room.isFull, isTrue);
  });

  test('gameplay actions fail cleanly before a match exists', () {
    final a = addGuest('a');
    expect(
      () => room.submitClue(a, {'clue': 'x', 'number': 1}),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => room.guessCard(a, {'cardId': 'card_1'}),
      throwsA(isA<GameRuleException>()),
    );
    expect(() => room.endTurn(a), throwsA(isA<GameRuleException>()));
    expect(() => room.replay(host), throwsA(isA<GameRuleException>()));
    expect(room.expireTurnIfNeeded(), isFalse);
  });

  test('LanRoom.asInt accepts only whole finite numbers', () {
    expect(LanRoom.asInt(3), 3);
    expect(LanRoom.asInt(3.0), 3);
    expect(LanRoom.asInt(3.5), isNull);
    expect(LanRoom.asInt('3'), isNull);
    expect(LanRoom.asInt(double.infinity), isNull);
    expect(LanRoom.asInt(null), isNull);
  });

  group('RequestGuard / JoinThrottle', () {
    test('allows 40 messages per minute, then refuses, then recovers', () {
      final s = addGuest('a');
      final t0 = clock();
      for (var i = 0; i < LanLimits.maxMessagesPerMinute; i++) {
        expect(RequestGuard.allow(s, t0), isTrue);
      }
      expect(RequestGuard.allow(s, t0), isFalse);
      expect(
        RequestGuard.allow(s, t0.add(const Duration(seconds: 61))),
        isTrue,
      );
    });

    test(
      'duplicate request ids are detected and the tracking set is bounded',
      () {
        final s = addGuest('a');
        final now = clock();
        expect(RequestGuard.isDuplicate(s, 'x', now), isFalse);
        expect(RequestGuard.isDuplicate(s, 'x', now), isTrue);
        for (var i = 0; i < 400; i++) {
          RequestGuard.isDuplicate(s, 'id$i', now);
        }
        expect(
          s.requestIds.length,
          lessThanOrEqualTo(LanLimits.maxTrackedRequestIds),
        );
      },
    );

    test(
      'an address is blocked after 20 failures and unblocked after the window',
      () {
        final throttle = JoinThrottle(clock: clock.call);
        for (var i = 0; i < LanLimits.maxFailedJoinsPerAddress; i++) {
          expect(throttle.isBlocked('1.2.3.4'), isFalse);
          throttle.recordFailure('1.2.3.4');
        }
        expect(throttle.isBlocked('1.2.3.4'), isTrue);
        expect(throttle.isBlocked('5.6.7.8'), isFalse);
        clock.advance(const Duration(seconds: 61));
        expect(throttle.isBlocked('1.2.3.4'), isFalse);
      },
    );
  });

  test('private address ranking prefers 192.168, then 10., then 172.16-31', () {
    expect(LocalAddress.privateRank('192.168.1.5'), 0);
    expect(LocalAddress.privateRank('10.1.2.3'), 1);
    expect(LocalAddress.privateRank('172.20.0.1'), 2);
    expect(LocalAddress.privateRank('172.32.0.1'), 3);
    expect(LocalAddress.privateRank('8.8.8.8'), 3);
  });
}
