class Validators {
  const Validators._();

  static const int nicknameMinLength = 2;
  static const int nicknameMaxLength = 18;

  /// Control characters (including newlines/tabs) and Unicode bidi-override
  /// characters are rejected *before* whitespace is normalised, so they cannot
  /// be disguised as ordinary spaces or used to spoof other players' names.
  static final RegExp _forbidden = RegExp(
    r'[<>\u0000-\u001F\u007F\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );

  static String nickname(String raw) {
    if (_forbidden.hasMatch(raw)) {
      throw const FormatException('Nickname contains unsupported characters.');
    }
    final value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.length < nicknameMinLength || value.length > nicknameMaxLength) {
      throw const FormatException('Nickname must be 2–18 characters.');
    }
    return value;
  }

  /// Case-insensitive key used to detect duplicate nicknames in one room.
  static String nicknameKey(String nickname) => nickname.toLowerCase();

  static String ipv4(String raw) {
    final value = raw.trim();
    final parts = value.split('.');
    if (parts.length != 4 ||
        parts.any((part) {
          final n = int.tryParse(part);
          return n == null || n < 0 || n > 255 || part.isEmpty;
        })) {
      throw const FormatException('Enter a valid IPv4 address.');
    }
    return value;
  }
}
