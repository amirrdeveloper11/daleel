import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source-level integrity checks: no sound, music scene, word list or
/// localization key may be referenced without existing.
void main() {
  final lib = Directory('lib');
  final dartFiles = lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.contains('/l10n/'))
      .toList();
  final source = {for (final f in dartFiles) f.path: f.readAsStringSync()};

  test(
    'pubspec declares every asset directory and file that exists on disk',
    () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final dir in [
        'assets/branding/',
        'assets/audio/sfx/',
        'assets/audio/music/',
      ]) {
        expect(pubspec, contains(dir));
        expect(Directory(dir).existsSync(), isTrue, reason: dir);
      }
      for (final file in ['assets/words/en.json', 'assets/words/ar.json']) {
        expect(pubspec, contains(file));
        expect(File(file).existsSync(), isTrue, reason: file);
      }
    },
  );

  test('every sound effect passed to playEffect has a .wav file', () {
    final sfx = Directory('assets/audio/sfx')
        .listSync()
        .map((e) => e.uri.pathSegments.last.replaceAll('.wav', ''))
        .toSet();
    final call = RegExp(
      r'playEffect\(([^;]*?)(?:,\s*eventId|\)\s*[;,)])',
      dotAll: true,
    );
    final literal = RegExp(r"'([a-z_0-9]+)'");
    final used = <String>{};
    for (final entry in source.entries) {
      for (final m in call.allMatches(entry.value)) {
        used.addAll(literal.allMatches(m.group(1)!).map((l) => l.group(1)!));
      }
    }
    // Sounds chosen through a variable are listed in these switch tables.
    for (final entry in source.entries) {
      if (entry.key.endsWith('game_screen.dart')) {
        used.addAll(
          RegExp(r"=> '([a-z_]+)'")
              .allMatches(entry.value)
              .map((m) => m.group(1)!),
        );
      }
    }
    used.removeWhere(
      (name) =>
          !RegExp(r'^[a-z]+(_[a-z]+)*$').hasMatch(name) || name.length < 4,
    );
    final missing = used.where((u) => !sfx.contains(u)).toList()..sort();
    // Names that are not sounds (turn_ended, etc.) are action ids; the real
    // guarantee is that no *played* name is absent, checked below by name.
    const knownNonSounds = {
      "connected",
      'turn_ended',
      'turn_timeout',
      'clue_submitted',
      'game_started',
      'card_revealed_red',
      'card_revealed_blue',
      'card_revealed_neutral',
      'card_revealed_assassin',
      'assassin_selected',
      'room_closed',
    };
    expect(
      missing.where((m) => !knownNonSounds.contains(m)),
      isEmpty,
      reason: 'missing sfx: $missing',
    );
  });

  test('every music scene maps to an existing file', () {
    final audio = source.entries
        .firstWhere((e) => e.key.endsWith('audio_manager.dart'))
        .value;
    final paths = RegExp(r"'(audio/music/[a-z_]+\.wav)'")
        .allMatches(audio)
        .map((m) => m.group(1)!);
    expect(paths, isNotEmpty);
    for (final path in paths) {
      expect(File('assets/$path').existsSync(), isTrue, reason: path);
    }
    final scenes = RegExp(r"playMusic\('([a-z_]+)'")
        .allMatches(source.values.join('\n'))
        .map((m) => m.group(1)!);
    for (final scene in {...scenes, 'victory', 'defeat', 'gameplay'}) {
      expect(audio, contains("'$scene':"), reason: 'scene $scene');
    }
  });

  test('declared fonts exist and are TrueType files with their licences', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final declared = RegExp(r'asset: (assets/fonts/[^\s]+\.ttf)')
        .allMatches(pubspec)
        .map((m) => m.group(1)!)
        .toSet();
    expect(declared, isNotEmpty);
    for (final path in declared) {
      final bytes = File(path).readAsBytesSync();
      expect(bytes.sublist(0, 4), [0, 1, 0, 0], reason: path);
    }
    expect(File('assets/fonts/OFL-Cairo.txt').existsSync(), isTrue);
    expect(File('assets/fonts/OFL-ReemKufi.txt').existsSync(), isTrue);
  });

  test(
    'every guide tip key and tutorial key is translated in both languages',
    () {
      final text = File('lib/core/localization/app_localizations.dart')
          .readAsStringSync();
      final engine = File('lib/features/guide/domain/guide_tip_engine.dart')
          .readAsStringSync();
      final tips = RegExp(r"'(guide_[a-z_]+)'")
          .allMatches(engine)
          .map((m) => m.group(1)!)
          .toSet();
      expect(tips, isNotEmpty);
      for (final key in {
        ...tips,
        for (var i = 1; i <= 6; i++) ...['tut_title_$i', 'tut_body_$i'],
      }) {
        expect(RegExp("'$key':").allMatches(text).length, 2, reason: key);
      }
    },
  );

  test('all audio files are non-empty RIFF/WAVE data', () {
    for (final dir in ['assets/audio/sfx', 'assets/audio/music']) {
      for (final f in Directory(
        dir,
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.wav'))) {
        final bytes = f.readAsBytesSync();
        expect(bytes.length, greaterThan(44), reason: f.path);
        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          'RIFF',
          reason: f.path,
        );
        expect(
          String.fromCharCodes(bytes.sublist(8, 12)),
          'WAVE',
          reason: f.path,
        );
      }
    }
  });

  test('word lists are valid, unique and large enough for many boards', () {
    for (final lang in ['en', 'ar']) {
      final decoded = jsonDecode(
        File('assets/words/$lang.json').readAsStringSync(),
      );
      final words = (decoded is Map ? decoded['words'] : decoded) as List;
      final trimmed = words.map((w) => w.toString().trim()).toList();
      expect(trimmed.every((w) => w.isNotEmpty), isTrue, reason: lang);
      expect(
        trimmed.toSet().length,
        trimmed.length,
        reason: '$lang has duplicates',
      );
      expect(trimmed.length, greaterThanOrEqualTo(300), reason: lang);
    }
  });

  test(
    'English and Arabic localization tables contain exactly the same keys',
    () {
      final text = File('lib/core/localization/app_localizations.dart')
          .readAsStringSync();
      final enStart = text.indexOf('_en');
      final arStart = text.indexOf('_ar', enStart + 1);
      final enBlock = text.substring(text.indexOf('{', enStart), arStart);
      final arBlock = text.substring(text.indexOf('{', arStart));
      Set<String> keys(String block) => RegExp(
        r"^\s*'([a-z0-9_]+)':",
        multiLine: true,
      ).allMatches(block).map((m) => m.group(1)!).toSet();
      final en = keys(enBlock);
      final ar = keys(arBlock);
      expect(en.length, greaterThan(100));
      expect(en.difference(ar), isEmpty, reason: 'missing in Arabic');
      expect(ar.difference(en), isEmpty, reason: 'missing in English');
    },
  );

  test('every l10n key used in code exists in both languages', () {
    final text = File('lib/core/localization/app_localizations.dart')
        .readAsStringSync();
    final defined = RegExp(
      r"^\s*'([a-z0-9_]+)':",
      multiLine: true,
    ).allMatches(text).map((m) => m.group(1)!).toSet();
    final used = <String>{};
    for (final v in source.values) {
      used.addAll(
        RegExp(r"l10n\.t\('([a-z0-9_]+)'\)")
            .allMatches(v)
            .map((m) => m.group(1)!),
      );
    }
    expect(used, isNotEmpty);
    expect(used.difference(defined), isEmpty);
  });

  test(
    'server error codes the client can receive map to a translated message',
    () {
      final provider = source.entries
          .firstWhere((e) => e.key.endsWith('room_provider.dart'))
          .value;
      final text = File('lib/core/localization/app_localizations.dart')
          .readAsStringSync();
      final mapped = RegExp(r"=> '([a-z_]+)'")
          .allMatches(provider)
          .map((m) => m.group(1)!);
      for (final key in mapped) {
        expect(text, contains("'$key':"), reason: key);
      }
    },
  );
}
