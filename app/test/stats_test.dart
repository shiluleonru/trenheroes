import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/data/stats.dart';

MatchStatEntry e({
  int runs = 0,
  int balls = 0,
  int wickets = 0,
  int conceded = 0,
  int catches = 0,
  int runOuts = 0,
  String match = '',
}) =>
    MatchStatEntry(
        uid: 'u',
        matchName: match,
        playedOn: DateTime(2026, 12, 7),
        runs: runs,
        balls: balls,
        wickets: wickets,
        runsConceded: conceded,
        catches: catches,
        runOuts: runOuts);

void main() {
  test('computeStats aggregates career totals', () {
    final s = computeStats([
      e(runs: 102, balls: 58, catches: 1),
      e(runs: 55, balls: 40, wickets: 5, conceded: 21, runOuts: 1),
      e(runs: 3, balls: -4, wickets: 2),
    ]);
    expect(s.matches, 3);
    expect(s.runs, 160);
    expect(s.ballsFaced, 98);
    expect(s.highScore, 102);
    expect(s.hundreds, 1);
    expect(s.fifties, 1);
    expect(s.wickets, 7);
    expect(s.bestWickets, 5);
    expect(s.fiveWicketHauls, 1);
    expect(s.dismissals, 2);
    expect(s.toMap()['dismissals'], 2);
  });

  test('first hundred is cheered with the innings', () {
    final latest = e(runs: 102, balls: 58, match: 'Trenser League');
    final before = computeStats([e(runs: 40, balls: 30)]);
    final after = computeStats([e(runs: 40, balls: 30), latest]);
    final m = milestonesCrossed('Rahul Menon', before, after, latest);
    expect(m.map((x) => x.key), ['hundred-1']);
    expect(m.single.title, 'Rahul Menon hit their first 100');
    expect(m.single.detail, '102 off 58 balls · Trenser League');
  });

  test('career totals are cheered when crossed', () {
    final latest = e(runs: 20, wickets: 1);
    final before = computeStats([e(runs: 240, wickets: 9)]);
    final after = computeStats([e(runs: 240, wickets: 9), latest]);
    expect(milestonesCrossed('Asha', before, after, latest).map((x) => x.key),
        ['runs-250', 'wickets-10']);
  });

  test('no milestone, no cheer', () {
    final s = computeStats([e(runs: 12)]);
    expect(milestonesCrossed('Asha', s, s, null), isEmpty);
  });

  test('opponentOf reads our opponent from either side', () {
    expect(opponentOf('Trenser Whites vs Avenue'), 'Avenue');
    expect(opponentOf('ROYAL KINGS v trenser whites'), 'ROYAL KINGS');
    expect(opponentOf('League final'), isNull);
    expect(opponentOf('Avenue vs Maestros'), isNull);
  });

  test('correcting a score down undoes only the milestones it lost', () {
    final before = computeStats([e(runs: 200), e(runs: 52)]);
    final after = computeStats([e(runs: 200), e(runs: 45)]);
    expect(milestonesUndone(before, after), ['fifty-1', 'runs-250']);
    expect(milestonesUndone(after, before), isEmpty);
  });
}
