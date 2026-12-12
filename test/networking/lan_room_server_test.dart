import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:daleel/features/game/domain/services/game_engine.dart';
import 'package:daleel/features/rooms/data/services/lan_room_server.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/lan_test_peer.dart';

/// Real-socket tests: every case talks to the server over loopback WebSockets.
void main() {
  late LanRoomServer server;
  late FakeClock clock;
  late CreatedRoom room;
  late TestPeer host;
  final peers = <TestPeer>[];

  setUp(() async {
    clock = FakeClock();
    server = LanRoomServer(
      engine: GameEngine(random: Random(7), clock: clock.call),
      clock: clock.call,
      hostReconnectGrace: const Duration(milliseconds: 400),
      lobbyDisconnectGrace: const Duration(milliseconds: 300),
    );
    room = await server.createRoom(nickname: 'Host', languageCode: 'en');
    host = await TestPeer.join(
      room.port,
      roomCode: room.roomCode,
      sessionToken: room.hostToken,
    );
    await host.joined();
    peers
      ..clear()
      ..add(host);
  });

  tearDown(() async {
    for (final peer in peers) {
      await peer.close();
    }
    await server.close();
  });

  Future<TestPeer> guest(String name, {bool invite = true}) async {
    final peer = await TestPeer.join(
      room.port,
      roomCode: room.roomCode,
      inviteToken: invite ? room.inviteToken : null,
      nickname: name,
    );
    peers.add(peer);
    await peer.joined();
    return peer;
  }

  Future<void> assign(TestPeer peer, String team, String role) async {
    expect(
      (await peer.actAndWait('select_team', {'team': team}))['type'],
      'ack',
    );
    expect(
      (await peer.actAndWait('select_role', {'role': role}))['type'],
      'ack',
    );
  }

  /// host=red spymaster, a=red operative, b=blue spymaster, c=blue operative.
  Future<({TestPeer a, TestPeer b, TestPeer c})> readyLobby() async {
    final a = await guest('Alice');
    final b = await guest('Bob');
    final c = await guest('Cara');
    await assign(host, 'red', 'spymaster');
    await assign(a, 'red', 'operative');
    await assign(b, 'blue', 'spymaster');
    await assign(c, 'blue', 'operative');
    return (a: a, b: b, c: c);
  }

  TestPeer byTeamRole(
    Map<String, TestPeer> all,
    Map<String, dynamic> game,
    String team,
    String role,
  ) {
    for (final p in (game['players'] as List).cast<Map<String, dynamic>>()) {
      if (p['team'] == team && p['role'] == role) return all[p['id']]!;
    }
    throw StateError('No $team $role');
  }

  group('joining', () {
    test('a guest with the invitation joins and the host sees them', () async {
      final a = await guest('Alice');
      expect(a.players(a.latestState!), hasLength(2));
      final seen = await host.stateWhere((s) => host.players(s).length == 2);
      expect(host.players(seen).map((p) => p['nickname']), contains('Alice'));
    });

    test('wrong room code and wrong invitation are rejected', () async {
      final wrongRoom = await TestPeer.join(
        room.port,
        roomCode: 'ZZZZZZ',
        nickname: 'Eve',
      );
      peers.add(wrongRoom);
      expect((await wrongRoom.waitForType('error'))['code'], 'wrong_room');
      final wrongInvite = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        inviteToken: 'nope',
        nickname: 'Eve',
      );
      peers.add(wrongInvite);
      expect(
        (await wrongInvite.waitForType('error'))['code'],
        'invalid_invitation',
      );
    });

    test(
      'duplicate nicknames are rejected case-insensitively, including the host',
      () async {
        await guest('Alice');
        for (final name in ['alice', 'ALICE ', 'host']) {
          final dup = await TestPeer.join(
            room.port,
            roomCode: room.roomCode,
            inviteToken: room.inviteToken,
            nickname: name,
          );
          peers.add(dup);
          expect(
            (await dup.waitForType('error'))['code'],
            'nickname_taken',
            reason: name,
          );
        }
      },
    );

    test('control characters in nicknames are rejected', () async {
      final bad = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        inviteToken: room.inviteToken,
        nickname: 'bad\nname',
      );
      peers.add(bad);
      expect((await bad.waitForType('error'))['code'], 'invalid_nickname');
    });

    test('the room holds at most eight players', () async {
      for (var i = 0; i < 7; i++) {
        await guest('P$i');
      }
      final ninth = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        inviteToken: room.inviteToken,
        nickname: 'Late',
      );
      peers.add(ninth);
      expect((await ninth.waitForType('error'))['code'], 'room_full');
    });

    test('a locked room refuses new players', () async {
      expect(
        (await host.actAndWait('lock_room', {'locked': true}))['type'],
        'ack',
      );
      final late = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        inviteToken: room.inviteToken,
        nickname: 'Late',
      );
      peers.add(late);
      expect((await late.waitForType('error'))['code'], 'room_locked');
    });

    test('reconnecting with the session token reuses the same seat', () async {
      final a = await guest('Alice');
      final id = a.playerId!;
      final token = a.token!;
      await a.drop();
      final again = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        sessionToken: token,
      );
      peers.add(again);
      expect((await again.joined())['playerId'], id);
      final state = await host.stateWhere((s) {
        final list = host.players(s);
        return list.length == 2 && list.every((p) => p['connected'] == true);
      });
      expect(host.players(state).where((p) => p['id'] == id), hasLength(1));
    });

    test('an unknown session token is rejected', () async {
      final ghost = await TestPeer.join(
        room.port,
        roomCode: room.roomCode,
        sessionToken: 'forged-token',
      );
      peers.add(ghost);
      expect((await ghost.waitForType('error'))['code'], 'session_expired');
    });
  });

  group('message validation', () {
    test(
      'malformed JSON and non-object JSON are rejected without closing',
      () async {
        final a = await guest('Alice');
        a.send('{not json');
        expect((await a.waitForType('error'))['code'], 'invalid_json');
        a.send('[1,2,3]');
        expect((await a.waitForType('error'))['code'], 'invalid_json');
        expect(
          (await a.actAndWait('select_team', {'team': 'red'}))['type'],
          'ack',
        );
      },
    );

    test(
      'oversized messages are rejected and the connection is closed',
      () async {
        final a = await guest('Alice');
        a.send(jsonEncode({'type': 'ping', 'pad': 'x' * 9000}));
        expect((await a.waitForType('error'))['code'], 'invalid_message');
        await a.socket.done.timeout(const Duration(seconds: 5));
        expect(a.socket.closeCode, isNotNull);
      },
    );

    test('actions before joining are refused', () async {
      final raw = await TestPeer.connect(room.port);
      peers.add(raw);
      raw.send({
        'type': 'select_team',
        'requestId': 'r1',
        'payload': {'team': 'red'},
      });
      expect((await raw.waitForType('error'))['code'], 'join_required');
    });

    test(
      'unknown actions, missing request ids and bad tokens are rejected',
      () async {
        final a = await guest('Alice');
        final unknown = await a.actAndWait('make_me_host');
        expect(unknown['type'], 'action_error');
        a.send({
          'type': 'select_team',
          'sessionToken': a.token,
          'payload': {'team': 'red'},
        });
        expect(
          (await a.waitForType('action_error'))['code'],
          'invalid_request',
        );
        a.send({
          'type': 'select_team',
          'sessionToken': 'wrong',
          'requestId': 'x',
          'payload': {'team': 'red'},
        });
        expect((await a.waitForType('action_error'))['code'], 'unauthorized');
      },
    );

    test(
      'malformed payload fields are rejected without crashing the server',
      () async {
        final a = await guest('Alice');
        expect(
          (await a.actAndWait('select_team', {'team': 42}))['code'],
          'rule_rejected',
        );
        expect(
          (await host.actAndWait('configure_timer', {'seconds': '30'}))['code'],
          'rule_rejected',
        );
        expect(
          (await host.actAndWait('configure_timer', {'seconds': 30.5}))['code'],
          'rule_rejected',
        );
        expect(
          (await host.actAndWait('configure_timer', {'seconds': 7}))['code'],
          'rule_rejected',
        );
        expect(
          (await a.actAndWait('select_team', {'team': 'red'}))['type'],
          'ack',
        );
      },
    );

    test(
      'a repeated request id is acknowledged but not processed twice',
      () async {
        final a = await guest('Alice');
        await a.result(a.act('select_team', {'team': 'red'}, 'same-id'));
        final repeat = await a.result(
          a.act('select_team', {'team': 'blue'}, 'same-id'),
        );
        expect(repeat['duplicate'], true);
        final state = await host.stateWhere(
          (s) => host.players(s).any((p) => p['team'] == 'red'),
        );
        expect(
          host
              .players(state)
              .firstWhere((p) => p['nickname'] == 'Alice')['team'],
          'red',
        );
      },
    );

    test('per-session rate limiting kicks in', () async {
      final a = await guest('Alice');
      Map<String, dynamic>? limited;
      for (var i = 0; i < 45 && limited == null; i++) {
        a.act('ping');
        if (i % 10 == 9)
          await Future<void>.delayed(const Duration(milliseconds: 30));
        limited = a.messages
            .where((m) => m['code'] == 'rate_limited')
            .firstOrNull;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(a.messages.where((m) => m['code'] == 'rate_limited'), isNotEmpty);
      expect(
        a.messages.firstWhere((m) => m['code'] == 'rate_limited')['type'],
        'action_error',
      );
    });

    test('repeated failed joins from one address are throttled', () async {
      for (var round = 0; round < 4; round++) {
        final p = await TestPeer.connect(room.port);
        for (var i = 0; i < 5; i++) {
          p.send({'type': 'join', 'roomCode': 'WRONG1', 'nickname': 'Eve'});
        }
        await p.socket.done.timeout(const Duration(seconds: 5));
      }
      await expectLater(
        WebSocket.connect('ws://127.0.0.1:${room.port}/ws'),
        throwsA(isA<WebSocketException>()),
      );
    });
  });

  group('permissions and lobby rules', () {
    test('guests cannot run host-only actions', () async {
      final a = await guest('Alice');
      for (final (type, payload) in <(String, Map<String, Object?>)>[
        ('configure_timer', {'seconds': 45}),
        ('lock_room', {'locked': true}),
        ('remove_player', {'playerId': host.playerId}),
        ('start_game', {}),
        ('replay', {}),
      ]) {
        final result = await a.actAndWait(type, payload);
        expect(result['type'], 'action_error', reason: type);
        expect(result['code'], 'rule_rejected', reason: type);
      }
    });

    test(
      'simultaneous Spymaster requests give the role to exactly one player',
      () async {
        final a = await guest('Alice');
        final b = await guest('Bob');
        await a.actAndWait('select_team', {'team': 'red'});
        await b.actAndWait('select_team', {'team': 'red'});
        final ra = a.act('select_role', {'role': 'spymaster'});
        final rb = b.act('select_role', {'role': 'spymaster'});
        final results = [await a.result(ra), await b.result(rb)];
        expect(results.where((r) => r['type'] == 'ack'), hasLength(1));
        expect(results.where((r) => r['type'] == 'action_error'), hasLength(1));
        final state = await host.stateWhere(
          (s) => host.players(s).any((p) => p['role'] == 'spymaster'),
        );
        expect(
          host.players(state).where((p) => p['role'] == 'spymaster'),
          hasLength(1),
        );
        // Every client's displayed state matches the authoritative one.
        final aState = await a.stateWhere(
          (s) => a.players(s).any((p) => p['role'] == 'spymaster'),
        );
        expect(
          a.players(aState).where((p) => p['role'] == 'spymaster'),
          hasLength(1),
        );
      },
    );

    test('choosing a role before a team is rejected; switching team clears the role', () async {
      final a = await guest('Alice');
      expect(
        (await a.actAndWait('select_role', {'role': 'operative'}))['type'],
        'action_error',
      );
      await assign(a, 'red', 'operative');
      await a.actAndWait('select_team', {'team': 'blue'});
      final state = await host.stateWhere(
        (s) => host.players(s).any((p) => p['team'] == 'blue'),
      );
      expect(
        host.players(state).firstWhere((p) => p['nickname'] == 'Alice')['role'],
        isNull,
      );
    });

    test(
      'the host can remove a lobby player and that player is told',
      () async {
        final a = await guest('Alice');
        expect(
          (await host.actAndWait('remove_player', {
            'playerId': a.playerId,
          }))['type'],
          'ack',
        );
        await a.waitForType('removed');
        final state = await host.stateWhere((s) => host.players(s).length == 1);
        expect(host.players(state).single['host'], true);
        await a.socket.done.timeout(const Duration(seconds: 5));
      },
    );

    test('the host cannot remove themselves', () async {
      expect(
        (await host.actAndWait('remove_player', {
          'playerId': host.playerId,
        }))['code'],
        'rule_rejected',
      );
    });

    test(
      'an identical selection does not trigger a duplicate snapshot',
      () async {
        final a = await guest('Alice');
        await a.actAndWait('select_team', {'team': 'red'});
        await a.stateWhere((s) => a.players(s).any((p) => p['team'] == 'red'));
        final before = a.count('room_state');
        await a.actAndWait('select_team', {'team': 'red'});
        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(a.count('room_state'), before);
      },
    );

    test('snapshot revisions only increase', () async {
      final a = await guest('Alice');
      await a.actAndWait('select_team', {'team': 'red'});
      await a.actAndWait('select_team', {'team': 'blue'});
      await a.actAndWait('select_team', {'team': 'red'});
      final revisions = a.messages
          .where((m) => m['revision'] != null)
          .map((m) => m['revision'] as int)
          .toList();
      expect(revisions.length, greaterThanOrEqualTo(3));
      for (var i = 1; i < revisions.length; i++) {
        expect(revisions[i] > revisions[i - 1], isTrue, reason: '$revisions');
      }
    });
  });

  group('player departure and stale lobby data', () {
    test('leaving the lobby on purpose frees the seat immediately', () async {
      final a = await guest('Alice');
      await host.stateWhere((s) => host.players(s).length == 2);
      expect((await a.actAndWait('leave_room'))['type'], 'ack');
      final state = await host.stateWhere((s) => host.players(s).length == 1);
      expect(host.players(state).single['nickname'], 'Host');
      await host.waitFor(
        (m) => m['type'] == 'player_left' && m['temporary'] == false,
      );
      // The nickname is available again.
      await guest('Alice');
    });

    test('a dropped lobby player is shown disconnected, then removed after the grace period', () async {
      final a = await guest('Alice');
      await host.stateWhere((s) => host.players(s).length == 2);
      await a.drop();
      await host.stateWhere(
        (s) => host
            .players(s)
            .any((p) => p['nickname'] == 'Alice' && p['connected'] == false),
      );
      final state = await host.stateWhere((s) => host.players(s).length == 1);
      expect(host.players(state).single['nickname'], 'Host');
    });

    test(
      'a disconnected seat blocks match start only while it is still listed',
      () async {
        final lobby = await readyLobby();
        await lobby.c.drop();
        await host.stateWhere(
          (s) => host.players(s).any((p) => p['connected'] == false),
        );
        final blocked = await host.actAndWait('start_game');
        expect(blocked['code'], 'rule_rejected');
      },
    );
  });

  group('host departure', () {
    test(
      'a graceful host exit notifies guests and closes the server',
      () async {
        final a = await guest('Alice');
        host.act('leave_room');
        final closed = await a.waitForType('room_closed');
        expect(closed['reason'], 'host_left');
        await a.socket.done.timeout(const Duration(seconds: 5));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(server.isRunning, isFalse);
        await expectLater(
          WebSocket.connect('ws://127.0.0.1:${room.port}/ws'),
          throwsA(anything),
        );
      },
    );

    test('closeRoom() delivers room_closed before the socket closes', () async {
      final a = await guest('Alice');
      await server.closeRoom(reason: 'host_left');
      expect((await a.waitForType('room_closed'))['reason'], 'host_left');
    });

    test('losing the host socket warns guests, then closes the room after the grace period', () async {
      final a = await guest('Alice');
      await host.drop();
      expect((await a.waitForType('host_status'))['connected'], false);
      final closed = await a.waitFor(
        (m) => m['type'] == 'room_closed',
        timeout: const Duration(seconds: 5),
      );
      expect(closed['reason'], 'host_timeout');
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(server.isRunning, isFalse);
    });

    test(
      'the host can reconnect inside the grace period and keep the room',
      () async {
        final a = await guest('Alice');
        final hostToken = room.hostToken;
        await host.drop();
        await a.waitFor(
          (m) => m['type'] == 'host_status' && m['connected'] == false,
        );
        final back = await TestPeer.join(
          room.port,
          roomCode: room.roomCode,
          sessionToken: hostToken,
        );
        peers.add(back);
        await back.joined();
        expect(
          (await a.waitFor(
            (m) => m['type'] == 'host_status' && m['connected'] == true,
          ))['connected'],
          true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 600));
        expect(server.isRunning, isTrue);
        expect(a.messages.where((m) => m['type'] == 'room_closed'), isEmpty);
      },
    );
  });

  group('match flow and authority', () {
    late ({TestPeer a, TestPeer b, TestPeer c}) lobby;
    late Map<String, TestPeer> byId;

    Future<Map<String, dynamic>> startMatch() async {
      lobby = await readyLobby();
      byId = {
        host.playerId!: host,
        lobby.a.playerId!: lobby.a,
        lobby.b.playerId!: lobby.b,
        lobby.c.playerId!: lobby.c,
      };
      expect((await host.actAndWait('start_game'))['type'], 'ack');
      return (await host.stateWhere((s) => s['game'] != null))['game']
          as Map<String, dynamic>;
    }

    test('only Spymasters receive the key; operatives never see unrevealed colours', () async {
      await startMatch();
      final spyView = await host.stateWhere((s) => s['game'] != null);
      final opView = await lobby.a.stateWhere((s) => s['game'] != null);
      final spyCards = ((spyView['game'] as Map)['cards'] as List).cast<Map>();
      final opCards = ((opView['game'] as Map)['cards'] as List).cast<Map>();
      expect(spyCards.every((c) => c.containsKey('color')), isTrue);
      expect(opCards.any((c) => c.containsKey('color')), isFalse);
    });

    test(
      'players cannot act out of turn, out of role, or edit state directly',
      () async {
        final game = await startMatch();
        final current = game['currentTeam'] as String;
        final other = current == 'red' ? 'blue' : 'red';
        final spy = byTeamRole(byId, game, current, 'spymaster');
        final op = byTeamRole(byId, game, current, 'operative');
        final otherSpy = byTeamRole(byId, game, other, 'spymaster');
        final otherOp = byTeamRole(byId, game, other, 'operative');

        expect(
          (await otherSpy.actAndWait('submit_clue', {
            'clue': 'wrong',
            'number': 1,
          }))['type'],
          'action_error',
        );
        expect(
          (await op.actAndWait('submit_clue', {
            'clue': 'wrong',
            'number': 1,
          }))['type'],
          'action_error',
        );
        expect(
          (await op.actAndWait('guess_card', {'cardId': 'card_1'}))['type'],
          'action_error',
          reason: 'no clue yet',
        );
        expect(
          (await spy.actAndWait('select_team', {'team': other}))['type'],
          'action_error',
          reason: 'lobby edit during match',
        );
        expect((await spy.actAndWait('start_game'))['type'], 'action_error');

        expect(
          (await spy.actAndWait('submit_clue', {
            'clue': 'water',
            'number': 1,
          }))['type'],
          'ack',
        );
        expect(
          (await spy.actAndWait('submit_clue', {
            'clue': 'again',
            'number': 1,
          }))['type'],
          'action_error',
        );
        expect(
          (await otherOp.actAndWait('guess_card', {
            'cardId': 'card_1',
          }))['type'],
          'action_error',
        );
        expect(
          (await spy.actAndWait('guess_card', {'cardId': 'card_1'}))['type'],
          'action_error',
          reason: 'spymaster cannot guess',
        );
        expect(
          (await op.actAndWait('guess_card', {'cardId': 'card_999'}))['type'],
          'action_error',
        );
      },
    );

    test('the same card cannot be revealed twice', () async {
      final game = await startMatch();
      final current = game['currentTeam'] as String;
      final spy = byTeamRole(byId, game, current, 'spymaster');
      final op = byTeamRole(byId, game, current, 'operative');
      final key =
          ((await spy.stateWhere((s) => s['game'] != null))['game']
                  as Map)['cards']
              as List;
      final own =
          key.cast<Map>().firstWhere((c) => c['color'] == current)['id']
              as String;
      await spy.actAndWait('submit_clue', {'clue': 'tree', 'number': 3});
      expect(
        (await op.actAndWait('guess_card', {'cardId': own}))['type'],
        'ack',
      );
      expect(
        (await op.actAndWait('guess_card', {'cardId': own}))['type'],
        'action_error',
      );
    });

    test('an assassin ends the match, reveals the board to everyone and allows a rematch', () async {
      final game = await startMatch();
      final current = game['currentTeam'] as String;
      final spy = byTeamRole(byId, game, current, 'spymaster');
      final op = byTeamRole(byId, game, current, 'operative');
      final key =
          ((await spy.stateWhere((s) => s['game'] != null))['game']
                  as Map)['cards']
              as List;
      final assassin =
          key.cast<Map>().firstWhere((c) => c['color'] == 'assassin')['id']
              as String;
      await spy.actAndWait('submit_clue', {'clue': 'doom', 'number': 1});
      expect(
        (await op.actAndWait('guess_card', {'cardId': assassin}))['type'],
        'ack',
      );
      final over = await op.stateWhere(
        (s) => (s['game'] as Map?)?['status'] != 'playing' && s['game'] != null,
      );
      final cards = ((over['game'] as Map)['cards'] as List).cast<Map>();
      expect(
        cards.every((c) => c.containsKey('color')),
        isTrue,
        reason: 'full board revealed at the end',
      );
      expect(
        (over['game'] as Map)['winner'],
        current == 'red' ? 'blue' : 'red',
      );
      // No further play is accepted.
      expect(
        (await op.actAndWait('guess_card', {'cardId': 'card_2'}))['type'],
        'action_error',
      );
      // Only the host may start the rematch, and it resets teams and roles.
      expect((await op.actAndWait('replay'))['type'], 'action_error');
      expect((await host.actAndWait('replay'))['type'], 'ack');
      final lobbyState = await op.stateWhere(
        (s) => s['game'] == null && (s['room'] as Map)['locked'] == false,
      );
      expect(
        op
            .players(lobbyState)
            .every((p) => p['team'] == null && p['role'] == null),
        isTrue,
      );
    });

    test('replay is refused while a match is still running', () async {
      await startMatch();
      expect((await host.actAndWait('replay'))['code'], 'rule_rejected');
    });
  });

  group('turn timer', () {
    test('the host configures the timer; invalid values and late changes are rejected', () async {
      expect(
        (await host.actAndWait('configure_timer', {'seconds': 45}))['type'],
        'ack',
      );
      final a = await guest('Alice');
      expect(((a.latestState!['room']) as Map)['turnDurationSeconds'], 45);
      expect(
        (await host.actAndWait('configure_timer', {'seconds': 61}))['type'],
        'action_error',
      );
    });

    test(
      'an expired turn passes to the other team and late actions are refused',
      () async {
        await host.actAndWait('configure_timer', {'seconds': 30});
        final lobby = await readyLobby();
        final all = {
          host.playerId!: host,
          lobby.a.playerId!: lobby.a,
          lobby.b.playerId!: lobby.b,
          lobby.c.playerId!: lobby.c,
        };
        await host.actAndWait('start_game');
        final started =
            (await host.stateWhere((s) => s['game'] != null))['game']
                as Map<String, dynamic>;
        expect(started['turnDurationSeconds'], 30);
        expect(
          started['turnDeadlineEpochMs'] -
              (started['serverTimeEpochMs'] as int),
          30000,
        );
        final current = started['currentTeam'] as String;
        final spy = byTeamRole(all, started, current, 'spymaster');

        clock.advance(const Duration(seconds: 31));
        final late = await spy.actAndWait('submit_clue', {
          'clue': 'late',
          'number': 1,
        });
        expect(late['type'], 'action_error');
        final next = await host.stateWhere(
          (s) => (s['game'] as Map?)?['turnNumber'] == 2,
        );
        final game = next['game'] as Map;
        expect(game['currentTeam'], current == 'red' ? 'blue' : 'red');
        expect(game['lastAction'], 'turn_timeout');
        expect(game['clue'], isNull);
        expect(
          (game['turnDeadlineEpochMs'] as int) >
              (game['serverTimeEpochMs'] as int),
          isTrue,
        );
      },
    );

    test('no-timer mode never expires a turn', () async {
      await host.actAndWait('configure_timer', {'seconds': 0});
      final lobby = await readyLobby();
      await host.actAndWait('start_game');
      final started =
          (await host.stateWhere((s) => s['game'] != null))['game']
              as Map<String, dynamic>;
      expect(started['turnDeadlineEpochMs'], isNull);
      clock.advance(const Duration(hours: 5));
      final current = started['currentTeam'] as String;
      final peers4 = {
        host.playerId!: host,
        lobby.a.playerId!: lobby.a,
        lobby.b.playerId!: lobby.b,
        lobby.c.playerId!: lobby.c,
      };
      final spy = byTeamRole(peers4, started, current, 'spymaster');
      expect(
        (await spy.actAndWait('submit_clue', {
          'clue': 'patient',
          'number': 1,
        }))['type'],
        'ack',
      );
    });

    test('the timer setting survives a rematch', () async {
      await host.actAndWait('configure_timer', {'seconds': 90});
      final lobby = await readyLobby();
      await host.actAndWait('start_game');
      final game =
          (await host.stateWhere((s) => s['game'] != null))['game']
              as Map<String, dynamic>;
      final all = {
        host.playerId!: host,
        lobby.a.playerId!: lobby.a,
        lobby.b.playerId!: lobby.b,
        lobby.c.playerId!: lobby.c,
      };
      final current = game['currentTeam'] as String;
      final spy = byTeamRole(all, game, current, 'spymaster');
      final op = byTeamRole(all, game, current, 'operative');
      final key =
          ((await spy.stateWhere((s) => s['game'] != null))['game']
                  as Map)['cards']
              as List;
      final assassin =
          key.cast<Map>().firstWhere((c) => c['color'] == 'assassin')['id']
              as String;
      await spy.actAndWait('submit_clue', {'clue': 'doom', 'number': 1});
      await op.actAndWait('guess_card', {'cardId': assassin});
      await host.actAndWait('replay');
      final lobbyState = await host.stateWhere(
        (s) => s['game'] == null && (s['room'] as Map)['locked'] == false,
      );
      expect((lobbyState['room'] as Map)['turnDurationSeconds'], 90);
      await assign(host, 'red', 'spymaster');
      await assign(lobby.a, 'red', 'operative');
      await assign(lobby.b, 'blue', 'spymaster');
      await assign(lobby.c, 'blue', 'operative');
      expect((await host.actAndWait('start_game'))['type'], 'ack');
      final again =
          (await host.stateWhere(
                (s) =>
                    s['game'] != null &&
                    (s['game'] as Map)['status'] == 'playing' &&
                    s != game,
              ))['game']
              as Map;
      expect(again['turnDurationSeconds'], 90);
      expect(again['turnNumber'], 1);
    });
  });
}
