import 'package:daleel/core/utils/secure_random.dart';
import 'package:daleel/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'invitation codes are six characters and use an ambiguity-safe alphabet',
    () {
      final secure = SecureRandomValues();
      for (var i = 0; i < 50; i++) {
        final code = secure.roomCode();
        expect(code, hasLength(6));
        expect(
          code,
          matches(RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$')),
        );
      }
    },
  );

  test('player tokens are long, unique, URL-safe opaque values', () {
    final secure = SecureRandomValues();
    final tokens = {for (var i = 0; i < 200; i++) secure.token(32)};
    expect(tokens, hasLength(200));
    for (final token in tokens) {
      expect(token.length, greaterThanOrEqualTo(40));
      expect(token, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
    }
  });

  test('constantTimeEquals compares like ==', () {
    expect(constantTimeEquals('abc', 'abc'), isTrue);
    expect(constantTimeEquals('abc', 'abd'), isFalse);
    expect(constantTimeEquals('abc', 'abcd'), isFalse);
    expect(constantTimeEquals('', ''), isTrue);
  });

  group('nickname validation', () {
    test('accepts normal names, trims and collapses spaces, keeps Arabic', () {
      expect(Validators.nickname('Amir'), 'Amir');
      expect(Validators.nickname('  Amir   Ali '), 'Amir Ali');
      expect(Validators.nickname('أمير'), 'أمير');
    });

    test('rejects length violations', () {
      expect(() => Validators.nickname('A'), throwsFormatException);
      expect(() => Validators.nickname('x' * 19), throwsFormatException);
      expect(Validators.nickname('x' * 18), hasLength(18));
    });

    test('regression: newline/tab are rejected instead of being silently turned into spaces', () {
      expect(() => Validators.nickname('bad\nname'), throwsFormatException);
      expect(() => Validators.nickname('bad\tname'), throwsFormatException);
      expect(() => Validators.nickname('bad\u0000name'), throwsFormatException);
    });

    test('rejects markup and bidi-override spoofing characters', () {
      expect(() => Validators.nickname('<b>hi</b>'), throwsFormatException);
      expect(() => Validators.nickname('abc\u202Edef'), throwsFormatException);
      expect(() => Validators.nickname('abc\u2066def'), throwsFormatException);
    });

    test('nicknameKey makes comparisons case-insensitive', () {
      expect(Validators.nicknameKey('Alice'), Validators.nicknameKey('aLICE'));
    });
  });

  test('IPv4 validation rejects malformed and out-of-range values', () {
    expect(Validators.ipv4('192.168.1.12'), '192.168.1.12');
    expect(Validators.ipv4(' 10.0.0.1 '), '10.0.0.1');
    for (final bad in [
      '127.0.0.999',
      'not-an-ip',
      '1.2.3',
      '1.2.3.4.5',
      '1..2.3',
      '-1.2.3.4',
    ]) {
      expect(() => Validators.ipv4(bad), throwsFormatException, reason: bad);
    }
  });
}
