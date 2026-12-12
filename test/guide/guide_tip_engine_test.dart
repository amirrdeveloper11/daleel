import 'package:daleel/features/guide/domain/guide_lobby_adapter.dart';
import 'package:daleel/features/guide/domain/guide_tip_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String tip(GuideContext c) => GuideTipEngine.tipKey(c);

  group('lobby tips', () {
    test('walks a new player through team, role, then waiting', () {
      expect(tip(const GuideContext()), 'guide_lobby_pick_team');
      expect(tip(const GuideContext(hasTeam: true)), 'guide_lobby_pick_role');
      expect(
        tip(const GuideContext(hasTeam: true, hasRole: true)),
        'guide_lobby_wait_host',
      );
    });

    test('host sees player-count, rule and ready tips', () {
      const base = GuideContext(isHost: true, hasTeam: true, hasRole: true);
      expect(
        tip(
          const GuideContext(
            isHost: true,
            hasTeam: true,
            hasRole: true,
            connectedPlayers: 2,
          ),
        ),
        'guide_lobby_need_players',
      );
      expect(
        tip(
          const GuideContext(
            isHost: true,
            hasTeam: true,
            hasRole: true,
            connectedPlayers: 4,
          ),
        ),
        'guide_lobby_fix_teams',
      );
      expect(
        tip(
          const GuideContext(
            isHost: true,
            hasTeam: true,
            hasRole: true,
            connectedPlayers: 4,
            lobbyReady: true,
          ),
        ),
        'guide_lobby_ready_host',
      );
      expect(base.isHost, isTrue);
    });

    test('a disconnected player takes priority over start tips', () {
      expect(
        tip(
          const GuideContext(
            isHost: true,
            hasTeam: true,
            hasRole: true,
            connectedPlayers: 4,
            lobbyReady: true,
            hasDisconnectedPlayers: true,
          ),
        ),
        'guide_lobby_reconnect',
      );
    });
  });

  group('game tips', () {
    test('spymaster tips follow the turn and clue state', () {
      expect(
        tip(
          const GuideContext(inGame: true, isSpymaster: true, isMyTurn: true),
        ),
        'guide_game_spy_clue',
      );
      expect(
        tip(
          const GuideContext(
            inGame: true,
            isSpymaster: true,
            isMyTurn: true,
            clueGiven: true,
          ),
        ),
        'guide_game_spy_watch',
      );
      expect(
        tip(const GuideContext(inGame: true, isSpymaster: true)),
        'guide_game_spy_wait',
      );
    });

    test('operative tips follow the turn and clue state', () {
      expect(
        tip(const GuideContext(inGame: true, isMyTurn: true)),
        'guide_game_op_wait_clue',
      );
      expect(
        tip(const GuideContext(inGame: true, isMyTurn: true, clueGiven: true)),
        'guide_game_op_guess',
      );
      expect(tip(const GuideContext(inGame: true)), 'guide_game_op_opponent');
    });

    test(
      'low time warns only the team whose turn it is, and only with a timer',
      () {
        const low = GuideContext(
          inGame: true,
          isMyTurn: true,
          timerEnabled: true,
          secondsLeft: 8,
        );
        expect(tip(low), 'guide_game_timer_low');
        expect(
          tip(
            const GuideContext(
              inGame: true,
              isMyTurn: false,
              timerEnabled: true,
              secondsLeft: 8,
            ),
          ),
          isNot('guide_game_timer_low'),
        );
        expect(
          tip(
            const GuideContext(
              inGame: true,
              isMyTurn: true,
              timerEnabled: false,
              secondsLeft: 8,
            ),
          ),
          isNot('guide_game_timer_low'),
        );
      },
    );

    test('game over wins over everything else', () {
      expect(
        tip(const GuideContext(inGame: true, gameOver: true, isMyTurn: true)),
        'guide_game_over',
      );
    });
  });

  test('tips are deterministic', () {
    const c = GuideContext(inGame: true, isMyTurn: true, clueGiven: true);
    expect({for (var i = 0; i < 20; i++) tip(c)}, hasLength(1));
  });

  group('lobby adapter (public information only)', () {
    final players = <Map<String, dynamic>>[
      {'id': 'h', 'team': 'red', 'role': 'spymaster', 'connected': true},
      {'id': 'g', 'team': null, 'role': null, 'connected': true},
      {'id': 'x', 'team': 'blue', 'role': 'operative', 'connected': false},
    ];

    test('maps my own team/role and the connection state', () {
      final host = GuideLobbyAdapter.fromLobby(
        players: players,
        myId: 'h',
        isHost: true,
        canStart: false,
      );
      expect(host.hasTeam && host.hasRole && host.isSpymaster, isTrue);
      expect(host.hasDisconnectedPlayers, isTrue);
      expect(host.connectedPlayers, 2);
      final guest = GuideLobbyAdapter.fromLobby(
        players: players,
        myId: 'g',
        isHost: false,
        canStart: false,
      );
      expect(guest.hasTeam, isFalse);
    });

    test('an unknown viewer id yields the first-step tip', () {
      final c = GuideLobbyAdapter.fromLobby(
        players: players,
        myId: 'nobody',
        isHost: false,
        canStart: false,
      );
      expect(tip(c), 'guide_lobby_pick_team');
    });
  });
}
