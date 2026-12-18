import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/data/scorecard_parser.dart';

/// Text that the app's PDF reader (pdfrx) gets from a real CricHeroes
/// scorecard PDF: Trenser Whites vs Alpha Blazers, 2026-12-11.
void main() {
  final parsed =
      parseScorecard(File('test/fixtures/cricheroes_scorecard.txt').readAsStringSync());
  final ours = parsed.playersOf(parsed.homeTeam!);
  ScorecardFigures f(String name) => ours.firstWhere((x) => x.name == name,
      orElse: () => throw StateError('$name not in $ours'));

  test('finds both teams and picks Trenser Whites', () {
    expect(parsed.teams, ['Trenser Whites', 'Alpha Blazers']);
    expect(parsed.homeTeam, 'Trenser Whites');
    expect(parsed.title('Trenser Whites'), 'Trenser Whites vs Alpha Blazers');
    expect(parsed.playedOn, DateTime(2026, 12, 11));
  });

  test('only Trenser Whites players, nobody from Alpha Blazers', () {
    final names = ours.map((x) => x.name).toSet();
    expect(names, {
      'GG', 'Joshin Joseph', 'Shafaf Shareef', 'Pranav P', 'Ragulkumar K V',
      'Vishnu ts', 'Arun Maidens', 'Shyju', 'Sreejith P', 'Shilu Leon',
      'AKHIL A A', 'Vaishak Venugopal',
    });
    for (final opp in ['Nycil Bose', 'Abhilash A S', 'Vijith V17', 'Rajeev S J']) {
      expect(names.contains(opp), isFalse, reason: opp);
    }
  });

  test('batting reads R and B past the minutes column', () {
    expect(f('Shilu Leon').runs, 11);
    expect(f('Shilu Leon').balls, 4);
    expect(f('Pranav P').runs, 10);
    expect(f('Pranav P').balls, 8);
    expect(f('Sreejith P').notOut, isTrue);
    expect(f('GG').runs, 2);
    expect(f('GG').balls, 6);
  });

  test('bowling reads O M R W from the ten-column table', () {
    expect(f('Arun Maidens').overs, 2);
    expect(f('Arun Maidens').runsConceded, 10);
    expect(f('Arun Maidens').wickets, 2);
    expect(f('Pranav P').overs, 1.3);
    expect(f('Pranav P').runsConceded, 14);
    expect(f('Shilu Leon').wickets, 1);
    expect(f('Shilu Leon').runsConceded, 13);
    expect(f('AKHIL A A').wickets, 1);
  });

  test('fielding from the Alpha Blazers innings goes to our fielders', () {
    expect(f('Sreejith P').catches, 2);
    expect(f('Sreejith P').runOuts, 1);
    expect(f('Shyju').catches, 1);
  });

  test("a player in both squads keeps each team's figures apart", () {
    // Tom Jacob batted for Alpha Blazers; he didn't bat or bowl for us.
    expect(ours.any((x) => x.name == 'Tom Jacob'), isFalse);
    final opp = parsed.playersOf('Alpha Blazers');
    expect(opp.firstWhere((x) => x.name == 'Tom Jacob').runs, 16);
    expect(opp.firstWhere((x) => x.name == 'Abhilash A S').catches, 3);
  });
}
