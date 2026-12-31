import 'models.dart';
import 'scorecard_parser.dart' show homeTeamName;

/// Career totals and milestones, calculated in the app when a captain saves
/// match figures (the free Spark plan has no Cloud Functions).

int _n(num? v) => v == null || v <= 0 ? 0 : v.floor();

PlayerStats computeStats(Iterable<MatchStatEntry> entries) {
  var matches = 0, runs = 0, balls = 0, hs = 0, fifties = 0, hundreds = 0;
  var wickets = 0, conceded = 0, best = 0, fivers = 0;
  var catches = 0, runOuts = 0, stumpings = 0;
  for (final e in entries) {
    final r = _n(e.runs), w = _n(e.wickets);
    matches++;
    runs += r;
    balls += _n(e.balls);
    if (r > hs) hs = r;
    if (r >= 100) {
      hundreds++;
    } else if (r >= 50) {
      fifties++;
    }
    wickets += w;
    conceded += _n(e.runsConceded);
    if (w > best) best = w;
    if (w >= 5) fivers++;
    catches += _n(e.catches);
    runOuts += _n(e.runOuts);
    stumpings += _n(e.stumpings);
  }
  return PlayerStats(
    matches: matches,
    runs: runs,
    ballsFaced: balls,
    highScore: hs,
    fifties: fifties,
    hundreds: hundreds,
    wickets: wickets,
    runsConceded: conceded,
    bestWickets: best,
    fiveWicketHauls: fivers,
    catches: catches,
    runOuts: runOuts,
    stumpings: stumpings,
  );
}

/// Our opponent in a match named 'Trenser Whites vs Avenue', or null when the
/// name doesn't have that shape.
String? opponentOf(String matchName) {
  final parts = matchName.split(RegExp(r'\s+vs?\.?\s+', caseSensitive: false));
  if (parts.length != 2) return null;
  String norm(String s) => s.trim().toLowerCase();
  if (norm(parts[0]) == norm(homeTeamName)) return parts[1].trim();
  if (norm(parts[1]) == norm(homeTeamName)) return parts[0].trim();
  return null;
}

/// Keys of cheers a correction made untrue, e.g. a fifty edited down to 45.
List<String> milestonesUndone(PlayerStats before, PlayerStats after) =>
    [for (final m in milestonesCrossed('', after, before, null)) m.key];

class Milestone {
  const Milestone(this.key, this.title, this.detail);

  /// Stable key, so the same milestone is never cheered twice.
  final String key;
  final String title, detail;
}

const _runMarks = [250, 500, 1000, 2000, 5000];
const _wicketMarks = [10, 25, 50, 100];
const _dismissalMarks = [10, 25, 50];

List<Milestone> milestonesCrossed(
    String name, PlayerStats before, PlayerStats after, MatchStatEntry? latest) {
  final out = <Milestone>[];
  final first = name.split(RegExp(r'\s+')).first;
  final match = latest == null || latest.matchName.isEmpty
      ? ''
      : ' · ${latest.matchName}';
  final innings = latest == null
      ? ''
      : '${_n(latest.runs)}${latest.notOut ? '*' : ''} off ${_n(latest.balls)} balls$match';

  if (after.hundreds > before.hundreds) {
    out.add(Milestone(
        'hundred-${after.hundreds}',
        after.hundreds == 1
            ? '$name hit their first 100'
            : '$name hit 100 number ${after.hundreds}',
        innings));
  } else if (after.fifties > before.fifties) {
    out.add(Milestone(
        'fifty-${after.fifties}',
        after.fifties == 1
            ? '$name hit their first 50'
            : '$first brings up fifty number ${after.fifties}',
        innings));
  }
  if (after.fiveWicketHauls > before.fiveWicketHauls) {
    out.add(Milestone(
        'fivefor-${after.fiveWicketHauls}',
        '$name took ${_n(latest?.wickets)} wickets in a match',
        '${_n(latest?.wickets)}/${_n(latest?.runsConceded)}$match'));
  }
  void totals(List<int> marks, int b, int a, String key, String label) {
    for (final m in marks) {
      if (b < m && a >= m) {
        out.add(Milestone('$key-$m', '$name reached $m $label',
            'Now on $a for Trenser'));
      }
    }
  }

  totals(_runMarks, before.runs, after.runs, 'runs', 'career runs');
  totals(_wicketMarks, before.wickets, after.wickets, 'wickets',
      'career wickets');
  totals(_dismissalMarks, before.dismissals, after.dismissals, 'dismissals',
      'fielding dismissals');
  return out;
}
