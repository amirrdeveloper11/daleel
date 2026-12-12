import 'package:daleel/features/settings/presentation/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults: English, system theme, audio on', () async {
    final s = SettingsProvider();
    await s.load();
    expect(s.locale.languageCode, 'en');
    expect(s.themeMode, ThemeMode.system);
    expect(s.masterAudio, isTrue);
    expect(s.musicVolume, closeTo(.24, .001));
  });

  test(
    'language, theme and every audio setting persist across a restart',
    () async {
      final first = SettingsProvider();
      await first.load();
      await first.setLocale('ar');
      await first.setTheme(ThemeMode.dark);
      await first.setMasterAudio(false);
      await first.setMusicEnabled(false);
      await first.setEffectsEnabled(false);
      await first.setMusicVolume(.5);
      await first.setEffectsVolume(.9);

      final restarted = SettingsProvider();
      await restarted.load();
      expect(restarted.isArabic, isTrue);
      expect(restarted.themeMode, ThemeMode.dark);
      expect(restarted.masterAudio, isFalse);
      expect(restarted.musicEnabled, isFalse);
      expect(restarted.effectsEnabled, isFalse);
      expect(restarted.musicVolume, closeTo(.5, .001));
      expect(restarted.effectsVolume, closeTo(.9, .001));
    },
  );

  test(
    'volumes are clamped to 0..1 and unsupported locales fall back to English',
    () async {
      final s = SettingsProvider();
      await s.load();
      await s.setMusicVolume(7);
      await s.setEffectsVolume(-3);
      expect(s.musicVolume, 1);
      expect(s.effectsVolume, 0);
      await s.setLocale('fr');
      expect(s.locale.languageCode, 'en');
    },
  );

  test(
    'previewing a volume notifies listeners but does not write to disk',
    () async {
      final s = SettingsProvider();
      await s.load();
      var notified = 0;
      s.addListener(() => notified++);
      s.previewMusicVolume(.8);
      expect(notified, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('daleel.audio.musicVolume'), isNull);
      await s.setMusicVolume(.8);
      expect(prefs.getDouble('daleel.audio.musicVolume'), closeTo(.8, .001));
    },
  );
}
