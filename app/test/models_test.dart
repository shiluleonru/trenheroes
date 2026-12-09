import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/data/cricheroes.dart';
import 'package:trenheroes/data/models.dart';

Practice _p(String id, {bool taken = true, List<String> attended = const []}) =>
    Practice(
        id: id,
        title: 'Nets',
        venue: 'Office ground',
        startsAt: DateTime(2026, 12, 5),
        attended: attended,
        attendanceTaken: taken);

void main() {
  group('attendancePercent', () {
    test('counts only practices where attendance was taken', () {
      final practices = [
        _p('1', attended: ['a', 'b']),
        _p('2', attended: ['a']),
        _p('3', attended: ['b']),
        _p('4', taken: false),
      ];
      expect(attendancePercent('a', practices), closeTo(66.7, 0.1));
      expect(attendancePercent('c', practices), 0);
    });

    test('is null when nothing has been marked', () {
      expect(attendancePercent('a', [_p('1', taken: false)]), isNull);
    });
  });

  group('normalizeCricHeroesUrl', () {
    test('accepts CricHeroes profile links', () {
      expect(normalizeCricHeroesUrl('https://cricheroes.com/player-profile/123/arjun'),
          'https://cricheroes.com/player-profile/123/arjun');
      expect(normalizeCricHeroesUrl('cricheroes.in/player-profile/9'),
          'https://cricheroes.in/player-profile/9');
      expect(normalizeCricHeroesUrl('http://www.cricheroes.com/p/1'),
          'https://www.cricheroes.com/p/1');
    });

    test('rejects other sites and empty input', () {
      expect(normalizeCricHeroesUrl(''), isNull);
      expect(normalizeCricHeroesUrl('https://example.com/cricheroes.com'), isNull);
      expect(normalizeCricHeroesUrl('https://cricheroes.com.evil.io/x'), isNull);
    });
  });

  test('strike rate and fielding dismissals', () {
    const s = PlayerStats(runs: 102, ballsFaced: 58, catches: 3, runOuts: 1);
    expect(s.strikeRate, closeTo(175.9, 0.1));
    expect(s.dismissals, 4);
    expect(const PlayerStats().strikeRate, isNull);
  });
}
