import 'package:daleel/core/design/damascus_background.dart';
import 'package:daleel/core/localization/app_localizations.dart';
import 'package:daleel/core/theme/daleel_theme.dart';
import 'package:daleel/features/game/presentation/widgets/word_card.dart';
import 'package:daleel/features/guide/domain/guide_tip_engine.dart';
import 'package:daleel/features/guide/presentation/guide_bubble.dart';
import 'package:daleel/features/instructions/presentation/widgets/tutorial_pager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child, {String locale = 'en'}) => MaterialApp(
  theme: DaleelTheme.dark(),
  locale: Locale(locale),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    DefaultWidgetsLocalizations.delegate,
    DefaultMaterialLocalizations.delegate,
  ],
  home: DamascusScaffold(
    body: Center(child: SizedBox(width: 120, height: 150, child: child)),
  ),
);

void main() {
  group('WordCard', () {
    testWidgets('shows the word and reports taps only when tappable', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          WordCard(
            word: 'Sun',
            color: null,
            revealed: false,
            spymaster: false,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('Sun'));
      expect(taps, 1);
      await tester.pumpWidget(
        app(
          const WordCard(
            word: 'Sun',
            color: null,
            revealed: false,
            spymaster: false,
            onTap: null,
          ),
        ),
      );
      await tester.tap(find.text('Sun'));
      expect(taps, 1);
    });

    testWidgets('flips when revealed and keeps the word readable', (
      tester,
    ) async {
      Widget card(bool revealed) => app(
        WordCard(
          word: 'Sea',
          color: revealed ? 'red' : null,
          revealed: revealed,
          spymaster: false,
          onTap: null,
        ),
      );
      await tester.pumpWidget(card(false));
      await tester.pumpWidget(card(true));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Sea'), findsOneWidget);
    });

    testWidgets('a card that starts revealed does not animate', (tester) async {
      await tester.pumpWidget(
        app(
          const WordCard(
            word: 'Key',
            color: 'blue',
            revealed: true,
            spymaster: false,
            onTap: null,
          ),
        ),
      );
      expect(find.text('Key'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets(
      'an unrevealed card hides colour from operatives but shows the key to spymasters',
      (tester) async {
        await tester.pumpWidget(
          app(
            const WordCard(
              word: 'Door',
              color: null,
              revealed: false,
              spymaster: false,
              onTap: null,
            ),
          ),
        );
        expect(find.byType(CustomPaint), findsWidgets);
        await tester.pumpWidget(
          app(
            const WordCard(
              word: 'Door',
              color: 'red',
              revealed: false,
              spymaster: true,
              onTap: null,
            ),
          ),
        );
        expect(find.text('Door'), findsOneWidget);
      },
    );
  });

  group('GuideBubble', () {
    testWidgets('renders English guidance in LTR', (tester) async {
      await tester.pumpWidget(app(const GuideBubble(context_: GuideContext())));
      expect(find.text('Choose a team to get started.'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(GuideBubble))),
        TextDirection.ltr,
      );
    });

    testWidgets('renders Arabic guidance in RTL', (tester) async {
      await tester.pumpWidget(
        app(const GuideBubble(context_: GuideContext()), locale: 'ar'),
      );
      expect(find.text('اختر فريقاً لتبدأ.'), findsOneWidget);
      expect(find.text('رفيق دليل'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(GuideBubble))),
        TextDirection.rtl,
      );
    });
  });

  group('TutorialPager', () {
    testWidgets('advances through six steps and then finishes', (tester) async {
      var finished = 0;
      tester.view.physicalSize = const Size(800, 1800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: DaleelTheme.dark(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
          ],
          home: Scaffold(body: TutorialPager(onFinish: () => finished++)),
        ),
      );
      expect(find.text('Two teams, one secret board'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Beat the clock'), findsOneWidget);
      await tester.tap(find.text('Start playing'));
      expect(finished, 1);
    });
  });
}
