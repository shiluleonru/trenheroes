import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/auth/domain.dart';

void main() {
  test('accepts trenser.com accounts in any case', () {
    expect(isTrenserEmail('arjun.nair@trenser.com'), isTrue);
    expect(isTrenserEmail(' Arjun.Nair@TRENSER.COM '), isTrue);
  });

  test('rejects everything else', () {
    for (final email in [
      null,
      '',
      'trenser.com',
      '@trenser.com',
      'someone@gmail.com',
      'someone@trenser.com.evil.io',
      'someone@eviltrenser.com',
      'someone@sub.trenser.com',
      'a@trenser.co',
    ]) {
      expect(isTrenserEmail(email), isFalse, reason: '$email');
    }
  });

  test('normalizes approved-list emails', () {
    expect(normalizeEmail(' Ravi.K@Gmail.com '), 'ravi.k@gmail.com');
    expect(normalizeEmail('arjun.nair@trenser.com'), 'arjun.nair@trenser.com');
    for (final bad in [
      null,
      '',
      'ravi',
      'ravi@gmail',
      '@gmail.com',
      'a b@gmail.com',
      'a@@gmail.com',
    ]) {
      expect(normalizeEmail(bad), isNull, reason: '$bad');
    }
  });

  test('keeps only Google account photo links', () {
    const ok = 'https://lh3.googleusercontent.com/a/ACg8ocK=s96-c';
    expect(googlePhotoUrl(ok), ok);
    for (final bad in [
      null,
      'http://lh3.googleusercontent.com/a/x',
      'https://evil.io/pixel.gif',
      'https://lh3.googleusercontent.com.evil.io/a',
      'https://evil.io/?u=https://lh3.googleusercontent.com/',
      'https://lh3.googleusercontent.com/${'x' * 500}',
    ]) {
      expect(googlePhotoUrl(bad), isNull, reason: '$bad');
    }
  });
}
