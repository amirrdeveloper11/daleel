import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app/daleel_app.dart';
import 'core/audio/audio_manager.dart';
import 'features/history/presentation/history_provider.dart';
import 'features/game/presentation/providers/game_provider.dart';
import 'features/rooms/presentation/providers/room_provider.dart';
import 'features/settings/presentation/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AudioManager.instance.initialize();
  final settings = SettingsProvider();
  final history = HistoryProvider();
  await Future.wait([settings.load(), history.load()]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: history),
        ChangeNotifierProvider(create: (_) => RoomProvider()),
        ChangeNotifierProxyProvider<RoomProvider, GameProvider>(
          create: (_) => GameProvider(),
          update: (_, room, game) => game!..updateSnapshot(room.game),
        ),
      ],
      child: const DaleelApp(),
    ),
  );
}
