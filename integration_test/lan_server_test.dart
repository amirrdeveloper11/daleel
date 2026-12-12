import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:daleel/features/game/domain/repositories/word_repository.dart';
import 'package:daleel/features/rooms/data/services/lan_room_server.dart';

class _Words implements WordRepository {
  @override
  Future<List<String>> loadWords(String languageCode) async =>
      List<String>.generate(60, (index) => 'Word$index');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LAN server authenticates a socket-bound player session and rejects a bad token', () async {
    final server = LanRoomServer(words: _Words());
    final room = await server.createRoom(nickname: 'Host', languageCode: 'en');
    final socket = await WebSocket.connect('ws://127.0.0.1:${room.port}/ws');
    final joined = Completer<Map<String, dynamic>>();
    final rejected = Completer<Map<String, dynamic>>();
    final sub = socket.listen((raw) {
      final message = jsonDecode(raw as String) as Map<String, dynamic>;
      if (message['type'] == 'joined' && !joined.isCompleted)
        joined.complete(message);
      if ((message['type'] == 'error' || message['type'] == 'action_error') &&
          !rejected.isCompleted)
        rejected.complete(message);
    });
    socket.add(
      jsonEncode({
        'type': 'join',
        'roomCode': room.roomCode,
        'nickname': 'Guest',
      }),
    );
    final response = await joined.future.timeout(const Duration(seconds: 5));
    expect(response['type'], 'joined');
    socket.add(
      jsonEncode({
        'type': 'select_team',
        'sessionToken': 'wrong-token',
        'requestId': 'request_1',
        'payload': {'team': 'red'},
      }),
    );
    final failure = await rejected.future.timeout(const Duration(seconds: 5));
    expect(failure['type'], 'action_error');
    expect(failure['code'], 'unauthorized');
    await sub.cancel();
    await socket.close();
    await server.close();
  });
}
