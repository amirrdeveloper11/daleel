import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/audio/audio_manager.dart';
import '../../../core/design/haptics.dart';

class SettingsProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.system;
  bool _onboardingComplete = false;
  bool _masterAudio = true;
  bool _musicEnabled = true;
  bool _effectsEnabled = true;
  double _musicVolume = .24;
  double _effectsVolume = .72;
  bool _hapticsEnabled = true;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get onboardingComplete => _onboardingComplete;
  bool get isArabic => _locale.languageCode == 'ar';
  bool get masterAudio => _masterAudio;
  bool get musicEnabled => _musicEnabled;
  bool get effectsEnabled => _effectsEnabled;
  double get musicVolume => _musicVolume;
  double get effectsVolume => _effectsVolume;
  bool get hapticsEnabled => _hapticsEnabled;

  void _applyAudio() => AudioManager.instance.configure(
    masterEnabled: _masterAudio,
    musicEnabled: _musicEnabled,
    effectsEnabled: _effectsEnabled,
    musicVolume: _musicVolume,
    effectsVolume: _effectsVolume,
  );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _locale = Locale(prefs.getString('daleel.locale') ?? 'en');
    final theme = prefs.getString('daleel.theme') ?? 'system';
    _themeMode = switch (theme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _onboardingComplete = prefs.getBool('daleel.onboarding') ?? false;
    _masterAudio = prefs.getBool('daleel.audio.master') ?? true;
    _musicEnabled = prefs.getBool('daleel.audio.music') ?? true;
    _effectsEnabled = prefs.getBool('daleel.audio.effects') ?? true;
    _musicVolume = prefs.getDouble('daleel.audio.musicVolume') ?? .24;
    _effectsVolume = prefs.getDouble('daleel.audio.effectsVolume') ?? .72;
    _hapticsEnabled = prefs.getBool('daleel.haptics') ?? true;
    Haptics.enabled = _hapticsEnabled;
    _applyAudio();
    notifyListeners();
  }

  Future<void> setHaptics(bool value) async {
    _hapticsEnabled = value;
    Haptics.enabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daleel.haptics', value);
  }

  Future<void> setLocale(String code) async {
    _locale = Locale(code == 'ar' ? 'ar' : 'en');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daleel.locale', _locale.languageCode);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daleel.theme', mode.name);
    notifyListeners();
  }

  Future<void> setMasterAudio(bool value) async {
    _masterAudio = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daleel.audio.master', value);
    _applyAudio();
    notifyListeners();
  }

  Future<void> setMusicEnabled(bool value) async {
    _musicEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daleel.audio.music', value);
    _applyAudio();
    notifyListeners();
  }

  Future<void> setEffectsEnabled(bool value) async {
    _effectsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daleel.audio.effects', value);
    _applyAudio();
    notifyListeners();
  }

  /// Live feedback while a slider is dragged: applies and repaints at once,
  /// without touching disk on every frame.
  void previewMusicVolume(double value) {
    _musicVolume = value.clamp(0, 1).toDouble();
    _applyAudio();
    notifyListeners();
  }

  void previewEffectsVolume(double value) {
    _effectsVolume = value.clamp(0, 1).toDouble();
    _applyAudio();
    notifyListeners();
  }

  Future<void> setMusicVolume(double value) async {
    previewMusicVolume(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('daleel.audio.musicVolume', _musicVolume);
  }

  Future<void> setEffectsVolume(double value) async {
    previewEffectsVolume(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('daleel.audio.effectsVolume', _effectsVolume);
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daleel.onboarding', true);
    notifyListeners();
  }
}
