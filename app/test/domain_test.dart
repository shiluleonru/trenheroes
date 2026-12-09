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
}
