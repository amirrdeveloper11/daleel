import 'package:daleel/core/localization/app_localizations.dart';
import 'package:daleel/features/game/presentation/widgets/turn_timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host({
    required int Function() now,
    required List<String> played,
    int? deadline,
    int turn = 1,
    int offset = 0,
    String locale = 'en',
  }) {
    return MaterialApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
        DefaultMaterialLocalizations.delegate,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => TurnTimer(
            deadlineEpochMs: deadline,
            durationSeconds: 30,
            clockOffsetMs: offset,
            turnNumber: turn,
            matchId: 'm1',
            l10n: AppLocalizations.of(context),
            nowMs: now,
            playEffect: (sound, id) async => played.add('$sound|$id'),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the remaining time and counts down with the clock', (
    tester,
  ) async {
    var wall = 1000000;
    final played = <String>[];
    await tester.pumpWidget(
      host(now: () => wall, played: played, deadline: wall + 25000),
    );
    expect(find.text('00:25'), findsOneWidget);
    wall += 10000;
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('00:15'), findsOneWidget);
    expect(played, isEmpty);
  });

  testWidgets(
    'applies the host clock offset so guests show the host countdown',
    (tester) async {
      final played = <String>[];
      // Local clock is 5 s ahead of the host; offset corrects it.
      await tester.pumpWidget(
        host(
          now: () => 1005000,
          played: played,
          deadline: 1030000,
          offset: -5000,
        ),
      );
      expect(find.text('00:25'), findsOneWidget);
    },
  );

  testWidgets(
    'plays the 10 s warning, 5 s critical and expiry sounds once each',
    (tester) async {
      var wall = 0;
      final played = <String>[];
      await tester.pumpWidget(
        host(now: () => wall, played: played, deadline: 30000),
      );
      for (final t in [20500, 20700, 25500, 25700, 30000, 30500]) {
        wall = t;
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(played.where((p) => p.startsWith('timer_warning')), hasLength(1));
      expect(played.where((p) => p.startsWith('timer_critical')), hasLength(1));
      expect(played.where((p) => p.startsWith('timer_expired')), hasLength(1));
      expect(find.byIcon(Icons.timer_rounded), findsOneWidget);
    },
  );

  testWidgets('a new turn re-arms the warnings', (tester) async {
    var wall = 0;
    final played = <String>[];
    await tester.pumpWidget(
      host(now: () => wall, played: played, deadline: 8000, turn: 1),
    );
    wall = 3000;
    await tester.pump(const Duration(milliseconds: 250));
    final firstTurn = played.length;
    await tester.pumpWidget(
      host(now: () => wall, played: played, deadline: 11000, turn: 2),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(played.length, greaterThan(firstTurn));
    expect(played.last, contains('m1-2'));
  });

  testWidgets('renders Arabic labels in an RTL locale', (tester) async {
    await tester.pumpWidget(
      host(now: () => 0, played: [], deadline: 20000, locale: 'ar'),
    );
    expect(
      find.text(AppLocalizations(const Locale('ar')).t('time_left')),
      findsOneWidget,
    );
  });
}
