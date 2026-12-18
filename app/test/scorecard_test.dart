import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/data/name_match.dart';
import 'package:trenheroes/data/scorecard_parser.dart';

const card = '''
Trenser XI 168/6 (20.0 Ov)
Batsman R B 4s 6s SR
Rahul Menon (c)
c Vivek b Sanjay 102 58 10 4 175.86
Arjun Nair† not out 31 22 3 1 140.91
Deepak S lbw b Sanjay 4 6 1 0 66.67
Kiran Raj run out (Vivek/Ajay) 0 1 0 0 0.00
Extras 12 (b 2, lb 3, w 6, nb 1)
Total 168/6 (20.0 Ov)
Did not bat: Meera Pillai

Bowler O M R W Eco 0s 4s 6s WD NB
Sanjay Kumar 4 0 28 2 7.00 9 3 1 1 0
Vivek T 4 1 30 0 7.50 8 2 2 0 0

Ozone CC 142/9 (20.0 Ov)
Batter R B 4s 6s SR
Ajay Varma c Arjun b Meera Pillai 22 18 2 1 122.22
Vivek T st Arjun Nair b Deepak S 15 12 1 1 125.00
Sanjay Kumar c & b Deepak S 7 9 0 0 77.78
Ravi M run out (Kiran) 3 5 0 0 60.00
Total 142/9

Bowling O M R W ECO
Meera Pillai 4 0 22 3 5.50
Deepak S 3.4 0 31 2 8.45
''';

PlayerProfile p(String uid, String name, {String? alias}) =>
    PlayerProfile(uid: uid, name: name, email: '$uid@trenser.com', scorecardName: alias);

void main() {
  final parsed = parseScorecard(card);
  ScorecardFigures f(String name) =>
      parsed.players.firstWhere((x) => x.name == name, orElse: () {
        throw StateError('$name not found in ${parsed.players}');
      });

  test('reads batting rows, with names on their own line or inline', () {
    expect(f('Rahul Menon').runs, 102);
    expect(f('Rahul Menon').balls, 58);
    expect(f('Rahul Menon').notOut, isFalse);
    expect(f('Arjun Nair').runs, 31);
    expect(f('Arjun Nair').notOut, isTrue);
    expect(f('Deepak S').runs, 4);
    expect(f('Kiran Raj').batted, isTrue);
  });

  test('reads bowling rows, including extra columns and part overs', () {
    expect(f('Meera Pillai').wickets, 3);
    expect(f('Meera Pillai').runsConceded, 22);
    expect(f('Deepak S').overs, 3.4);
    expect(f('Deepak S').wickets, 2);
    expect(f('Sanjay Kumar').wickets, 2);
  });

  test('credits catches, stumpings and run outs to the full name', () {
    expect(f('Arjun Nair').catches, 1); // "c Arjun"
    expect(f('Arjun Nair').stumpings, 1);
    expect(f('Deepak S').catches, 1); // c & b
    expect(f('Kiran Raj').runOuts, 1); // "run out (Kiran)"
    expect(f('Vivek T').catches, 1);
    expect(f('Vivek T').runOuts, 1);
  });

  test('puts each player in their team', () {
    expect(parsed.teams, ['Trenser XI', 'Ozone CC']);
    expect(parsed.homeTeam, 'Trenser XI');
    final ours = parsed.playersOf('Trenser XI').map((x) => x.name).toSet();
    expect(ours, containsAll(['Rahul Menon', 'Arjun Nair', 'Meera Pillai', 'Kiran Raj']));
    expect(ours.contains('Sanjay Kumar'), isFalse);
    expect(ours.contains('Vivek T'), isFalse);
  });

  test('skips extras, totals and did-not-bat lines', () {
    expect(parsed.players.any((x) => x.name.toLowerCase().startsWith('extras')),
        isFalse);
    expect(parsed.players.any((x) => x.name.toLowerCase().startsWith('total')),
        isFalse);
  });

  group('matching scorecard names to profiles', () {
    final profiles = [
      p('rahul', 'Rahul Menon'),
      p('arjun', 'Arjun Nair'),
      p('deepak', 'Deepak Sreedharan', alias: 'Deepak S'),
      p('meera', 'Meera Pillai'),
      p('kiran', 'Kiran Raj'),
      p('kiranb', 'Kiran Babu'),
    ];

    test('exact names, saved scorecard names and initials match', () {
      expect(bestProfileMatch('Rahul Menon', profiles)?.uid, 'rahul');
      expect(bestProfileMatch('Deepak S', profiles)?.uid, 'deepak');
      expect(bestProfileMatch('R Menon', profiles)?.uid, 'rahul');
      expect(bestProfileMatch('arjun nair', profiles)?.uid, 'arjun');
    });

    test('opponents and ambiguous first names stay unmatched', () {
      expect(bestProfileMatch('Sanjay Kumar', profiles), isNull);
      expect(bestProfileMatch('Kiran', profiles), isNull);
      expect(bestProfileMatch('Ajay Varma', profiles), isNull);
    });
  });
}
