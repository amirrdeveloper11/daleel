import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

class AudioManager with WidgetsBindingObserver {
  AudioManager._();
  static final AudioManager instance = AudioManager._();
  final AudioPlayer _music = AudioPlayer();
  final List<AudioPlayer> _effects = List.generate(3, (_) => AudioPlayer());
  final Set<String> _recentEvents = <String>{};
  int _effectCursor = 0;
  bool _initialized = false;
  bool _masterEnabled = true, _musicEnabled = true, _effectsEnabled = true;
  double _musicVolume = .24, _effectsVolume = .72;
  String? _currentMusic;
  String? _desiredMusic;
  Future<void> _musicQueue = Future<void>.value();
  bool _wasPlayingBeforePause = false;
  bool _pausedByLifecycle = false;

  static const Map<String, String> _musicAssets = {
    'menu': 'audio/music/menu.wav',
    'lobby': 'audio/music/lobby.wav',
    'gameplay': 'audio/music/gameplay.wav',
    'victory': 'audio/music/victory.wav',
    'defeat': 'audio/music/defeat.wav',
  };

  Future<void> initialize() async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);
    await _music.setReleaseMode(ReleaseMode.loop);
    for (final player in _effects) {
      await player.setReleaseMode(ReleaseMode.stop);
    }
    _initialized = true;
  }

  void configure({
    required bool masterEnabled,
    required bool musicEnabled,
    required bool effectsEnabled,
    required double musicVolume,
    required double effectsVolume,
  }) {
    _masterEnabled = masterEnabled;
    _musicEnabled = musicEnabled;
    _effectsEnabled = effectsEnabled;
    _musicVolume = musicVolume.clamp(0, 1).toDouble();
    _effectsVolume = effectsVolume.clamp(0, 1).toDouble();
    if (_initialized) {
      for (final player in _effects) {
        unawaited(
          player.setVolume(
            _masterEnabled && _effectsEnabled ? _effectsVolume : 0,
          ),
        );
      }
    }
    if (!_masterEnabled || !_musicEnabled) {
      unawaited(stopMusic(clearDesired: false));
    } else if (_desiredMusic != null) {
      unawaited(playMusic(_desiredMusic!));
    }
  }

  Future<void> playMusic(String scene) {
    _desiredMusic = scene;
    _musicQueue = _musicQueue.then(
      (_) => _transitionMusic(scene),
      onError: (Object _) => _transitionMusic(scene),
    );
    return _musicQueue;
  }

  Future<void> _transitionMusic(String scene) async {
    await initialize();
    final asset = _musicAssets[scene];
    if (asset == null || !_masterEnabled || !_musicEnabled) {
      _currentMusic = null;
      await _music.stop();
      return;
    }
    if (_currentMusic == scene && _music.state == PlayerState.playing) {
      await _music.setVolume(_musicVolume);
      return;
    }
    if (_music.state == PlayerState.playing) {
      for (var step = 4; step >= 0; step--) {
        await _music.setVolume(_musicVolume * step / 5);
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    }
    _currentMusic = scene;
    await _music.stop();
    await _music.setVolume(0);
    await _music.play(AssetSource(asset));
    for (var step = 1; step <= 5; step++) {
      await _music.setVolume(_musicVolume * step / 5);
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  }

  Future<void> stopMusic({bool clearDesired = true}) {
    _currentMusic = null;
    if (clearDesired) _desiredMusic = null;
    _musicQueue = _musicQueue.then(
      (_) async {
        if (_initialized) await _music.stop();
      },
      onError: (Object _) async {
        if (_initialized) await _music.stop();
      },
    );
    return _musicQueue;
  }

  Future<void> playEffect(String name, {String? eventId}) async {
    await initialize();
    if (!_masterEnabled || !_effectsEnabled || _effectsVolume <= 0) return;
    if (eventId != null && !_recentEvents.add(eventId)) return;
    if (_recentEvents.length > 128) _recentEvents.clear();
    final player = _effects[_effectCursor++ % _effects.length];
    final safeName = name.replaceAll(RegExp(r'[^a-z_]'), '');
    try {
      await player.stop();
      await player.setVolume(_effectsVolume);
      await player.play(AssetSource('audio/sfx/$safeName.wav'));
    } catch (_) {}
  }

  Future<void> testMusic() => playMusic('menu');
  Future<void> testEffect() => playEffect(
    'button_click',
    eventId: 'test-${DateTime.now().microsecondsSinceEpoch}',
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_initialized) return;
    final backgrounded =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached;
    if (backgrounded) {
      // `inactive` is followed by `paused`; only the first transition may
      // record whether music was playing, otherwise the second one would see
      // the already-paused player and music would never resume.
      if (!_pausedByLifecycle) {
        _wasPlayingBeforePause = _music.state == PlayerState.playing;
        _pausedByLifecycle = true;
      }
      unawaited(_music.pause());
      for (final player in _effects) {
        unawaited(player.stop());
      }
    } else if (state == AppLifecycleState.resumed) {
      final shouldResume =
          _pausedByLifecycle &&
          _wasPlayingBeforePause &&
          _masterEnabled &&
          _musicEnabled;
      _pausedByLifecycle = false;
      _wasPlayingBeforePause = false;
      if (shouldResume) unawaited(_music.resume());
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _music.dispose();
    for (final player in _effects) {
      await player.dispose();
    }
    _initialized = false;
  }
}
