import 'dart:convert';
import 'dart:math';

class SecureRandomValues {
  SecureRandomValues() : _random = Random.secure();
  final Random _random;
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String token([int bytes = 32]) {
    final values = List<int>.generate(bytes, (_) => _random.nextInt(256));
    return base64UrlEncode(values).replaceAll('=', '');
  }

  String roomCode([int length = 6]) => String.fromCharCodes(
    List<int>.generate(
      length,
      (_) => _alphabet.codeUnitAt(_random.nextInt(_alphabet.length)),
    ),
  );
}

/// Compares two secrets without returning early on the first differing
/// character, so response timing does not reveal how much of a token matched.
bool constantTimeEquals(String a, String b) {
  var diff = a.length ^ b.length;
  final length = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
