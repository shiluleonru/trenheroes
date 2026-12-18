/// Reads a cricket scorecard (text pasted from, or extracted from a PDF of,
/// a CricHeroes or similar scorecard) into per-player figures, team by team.
///
/// Works on the text one word at a time, so it copes both with rows that
/// come out on one line ("1 GG (RHB) c X b Y 2 6 3 0 0 33.33") and with PDF
/// text where every table cell is on its own line, as CricHeroes PDFs give.
/// The column headings ("R B M 4s 6s SR", "O M R W 0s 4s 6s WD NB Eco")
/// say how many numbers each row has and which is which.
///
/// Innings headings ("Trenser Whites 53/9 (8.0 Ov)") say which team is
/// batting: batting figures go to that team, bowling and fielding to the
/// other one. A captain reviews everything before it is saved.
library;

/// Our team. TrenHeroes is for Trenser Whites players only.
const homeTeamName = 'Trenser Whites';

class ScorecardFigures {
  ScorecardFigures(this.name, {this.team = ''});

  /// Name as written on the scorecard.
  String name;

  /// Team as written on the scorecard, or '' when the card doesn't say.
  final String team;
  bool batted = false;
  int runs = 0, balls = 0;
  bool notOut = false;
  bool bowled = false;
  double overs = 0;
  int maidens = 0, runsConceded = 0, wickets = 0;
  int catches = 0, runOuts = 0, stumpings = 0;

  bool get hasFielding => catches + runOuts + stumpings > 0;

  void absorb(ScorecardFigures o) {
    if (o.batted && !batted) {
      batted = true;
      runs = o.runs;
      balls = o.balls;
      notOut = o.notOut;
    }
    if (o.bowled && !bowled) {
      bowled = true;
      overs = o.overs;
      maidens = o.maidens;
      runsConceded = o.runsConceded;
      wickets = o.wickets;
    }
    catches += o.catches;
    runOuts += o.runOuts;
    stumpings += o.stumpings;
  }

  @override
  String toString() =>
      '$name: ${batted ? '$runs${notOut ? '*' : ''}($balls)' : '-'} '
      '${bowled ? '$overs-$maidens-$runsConceded-$wickets' : '-'} '
      'ct$catches ro$runOuts st$stumpings';
}

class ParsedScorecard {
  ParsedScorecard(this.players, {this.teams = const [], this.playedOn});

  /// Everyone on the card, both teams.
  final List<ScorecardFigures> players;

  /// Teams named in innings headings, in order of batting. Empty when the
  /// text has no innings headings (e.g. one pasted table).
  final List<String> teams;

  /// Match date, when the card shows one (CricHeroes: "2026-12-11, ...").
  final DateTime? playedOn;

  /// The Trenser Whites team as spelled on this card, or null if it isn't
  /// there. Falls back to the only team with "Trenser" in its name.
  String? get homeTeam {
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    for (final t in teams) {
      if (norm(t) == norm(homeTeamName)) return t;
    }
    final trenser =
        teams.where((t) => norm(t).contains('trenser')).toList();
    return trenser.length == 1 ? trenser.single : null;
  }

  /// Players of [team] only.
  List<ScorecardFigures> playersOf(String team) =>
      players.where((p) => p.team == team).toList();

  /// "Trenser Whites vs Alpha Blazers", our team first.
  String? title(String ourTeam) {
    final others = teams.where((t) => t != ourTeam).toList();
    return others.length == 1 ? '$ourTeam vs ${others.single}' : null;
  }
}

enum _Section { none, batting, bowling }

final _battingHeader =
    RegExp(r'\b(batsman|batsmen|batter|batters|batting)\b', caseSensitive: false);
final _bowlingHeader =
    RegExp(r'\b(bowler|bowlers|bowling)\b', caseSensitive: false);
final _sectionEnd = RegExp(
    r'^\s*(extras|total|fall of wickets|fow|did not bat|yet to bat|to bat|'
    r'partnerships?|match summary|result|player of the match)\b',
    caseSensitive: false);

/// Parts of a CricHeroes PDF that look like tables but aren't innings.
final _notInnings = RegExp(
    r'^\s*(best performances|playing squad|match officials|match details)\b',
    caseSensitive: false);

/// "Trenser Whites 53/9 (8.0 Ov)", "Ozone CC 142 (19.3 overs)",
/// "Trenser Whites 1st Innings", "Trenser Whites (1st Innings)".
final _inningsScore = RegExp(
    r'^(.+?)\s+\d{1,3}(?:\s*[/-]\s*\d{1,2})?\s*\(\s*\d{1,3}(?:\.\d)?\s*(?:ov|ovs|overs?)\s*\)',
    caseSensitive: false);
final _inningsWord = RegExp(
    r'^(.+?)\s*[(-]?\s*(?:1st|2nd|first|second)\s+innings\b',
    caseSensitive: false);

final _number = RegExp(r'^(\d+(?:\.\d+)?|-)$');
final _date = RegExp(r'\b(20\d\d)-(\d\d)-(\d\d)\b');

// Column headings: numbers each row has, and words that aren't numbers.
const _numberLabels = {
  'r', 'b', 'm', '4s', '6s', 'sr', 'o', 'w', '0s', 'eco', 'econ', 'er',
  'wd', 'nb', 'mins', 'dots', 'nbs', 'wds',
};
const _wordLabels = {
  'no', 'no.', 'status', 'name', 'players', 'player', 'batsman', 'batsmen',
  'batter', 'batters', 'batting', 'bowler', 'bowlers', 'bowling',
  'dismissal', 'how', 'out', '#',
};

final _dismissalStart = RegExp(
    r"\b(not out|c\s*&\s*b|c\s+|st\s+|lbw|run out|b\s+|retired|hit wicket|"
    r'obstructing|absent hurt|handled)',
    caseSensitive: false);
final _battingHand = RegExp(r'\((rhb|lhb)\)', caseSensitive: false);

String cleanPlayerName(String raw) => raw
    .replaceAll(
        RegExp(r'\(\s*(c|wk|c\s*&\s*wk|vc|sub|rhb|lhb)\s*\)', caseSensitive: false),
        '')
    .replaceAll(RegExp(r'[†*‡]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String? _inningsTeam(String line) {
  final m = _inningsScore.firstMatch(line) ?? _inningsWord.firstMatch(line);
  if (m == null) return null;
  final team = m.group(1)!
      .replaceFirst(RegExp(r'^total\b:?', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (team.isEmpty || team.length > 60) return null;
  if (_sectionEnd.hasMatch(team) || RegExp(r'^\d').hasMatch(team)) return null;
  return team;
}

/// Reads one table's column headings, in order.
class _Columns {
  final labels = <String>[];
  void addLine(String line, {bool afterKeyword = false}) {
    var tokens = line.split(' ');
    if (afterKeyword) {
      final i = tokens.indexWhere(
          (t) => _battingHeader.hasMatch(t) || _bowlingHeader.hasMatch(t));
      tokens = tokens.sublist(i + 1);
    }
    for (final t in tokens) {
      if (_numberLabels.contains(t.toLowerCase())) labels.add(t.toLowerCase());
    }
  }

  /// How many numbers a row has, or null if the headings didn't say.
  int? get count => labels.isEmpty ? null : labels.length;
  int index(String label, int fallback) {
    final i = labels.indexOf(label);
    return i < 0 ? fallback : i;
  }
}

bool _isLabelLine(String line) => line
    .split(' ')
    .every((t) => _numberLabels.contains(t.toLowerCase()) ||
        _wordLabels.contains(t.toLowerCase()));

ParsedScorecard parseScorecard(String text) {
  final lines = [
    for (final l in text.split(RegExp(r'\r?\n')))
      l.replaceAll('\t', ' ').replaceAll(RegExp(r'\s+'), ' ').trim()
  ].where((l) => l.isNotEmpty).toList();

  // Teams first, so fielders can be put in the right one.
  final teams = <String>[];
  for (final l in lines) {
    final t = _inningsTeam(l);
    if (t != null &&
        !teams.any((x) => x.toLowerCase() == t.toLowerCase())) {
      teams.add(t);
    }
  }
  String team(String t) =>
      teams.firstWhere((x) => x.toLowerCase() == t.toLowerCase(), orElse: () => t);
  String opponentOf(String? batting) {
    if (batting == null) return '';
    final others = teams.where((t) => t != batting).toList();
    return others.length == 1 ? others.single : '';
  }

  final byKey = <String, ScorecardFigures>{};
  ScorecardFigures fig(String raw, String team) {
    final name = cleanPlayerName(raw);
    return byKey.putIfAbsent('${team.toLowerCase()}|${name.toLowerCase()}',
        () => ScorecardFigures(name, team: team));
  }

  final hasInnings = teams.isNotEmpty;
  String? batting; // team batting in the current innings
  var section = _Section.none;
  var columns = _Columns();
  var readingHeadings = false;
  final words = <String>[];
  final numbers = <String>[];

  void endRow() {
    final name = words.join(' ').trim();
    final nums = List.of(numbers);
    words.clear();
    numbers.clear();
    if (name.isEmpty) return;
    if (section == _Section.batting) {
      if (nums.length < 2) return;
      String player, dismissal;
      final hand = _battingHand.firstMatch(name);
      final d = _dismissalStart.firstMatch(name);
      if (hand != null) {
        player = name.substring(0, hand.end);
        dismissal = name.substring(hand.end).trim();
      } else if (d != null && d.start > 0) {
        player = name.substring(0, d.start);
        dismissal = name.substring(d.start);
      } else {
        player = name;
        dismissal = '';
      }
      if (cleanPlayerName(player).isEmpty) return;
      int n(String label, int fallback) =>
          int.tryParse(nums.elementAtOrNull(columns.index(label, fallback)) ?? '') ?? 0;
      final f = fig(player, batting ?? '');
      f.batted = true;
      f.runs = n('r', 0);
      f.balls = n('b', 1);
      f.notOut = RegExp(r'not out|retired', caseSensitive: false)
              .hasMatch(dismissal) ||
          player.contains('*');
      _creditFielders(dismissal, (raw) => fig(raw, opponentOf(batting)));
    } else if (section == _Section.bowling) {
      if (nums.length < 4) return;
      if (cleanPlayerName(name).isEmpty) return;
      String v(String label, int fallback) =>
          nums.elementAtOrNull(columns.index(label, fallback)) ?? '0';
      final f = fig(name, opponentOf(batting));
      f.bowled = true;
      f.overs = double.tryParse(v('o', 0)) ?? 0;
      f.maidens = int.tryParse(v('m', 1)) ?? 0;
      f.runsConceded = int.tryParse(v('r', 2)) ?? 0;
      f.wickets = int.tryParse(v('w', 3)) ?? 0;
    }
  }

  void startSection(_Section s, String line) {
    endRow();
    section = s;
    columns = _Columns()..addLine(line, afterKeyword: true);
    readingHeadings = true;
  }

  for (final line in lines) {
    if (line.toLowerCase().contains('cricheroes.com') ||
        RegExp(r'^\d+ of \d+$').hasMatch(line)) {
      continue; // page footer
    }
    if (_notInnings.hasMatch(line)) {
      endRow();
      section = _Section.none;
      batting = null;
      continue;
    }
    final t = _inningsTeam(line);
    if (t != null) {
      endRow();
      batting = team(t);
      section = _Section.none;
      continue;
    }
    if (_sectionEnd.hasMatch(line)) {
      endRow();
      section = _Section.none;
      continue;
    }
    // On a card with innings headings, tables outside an innings
    // (best performances and the like) are summaries: skip them.
    final inInnings = !hasInnings || batting != null;
    final tokens = line.split(' ');
    final hasData = tokens.any((x) => _number.hasMatch(x));
    if (!hasData && line.length < 80) {
      if (_bowlingHeader.hasMatch(line)) {
        if (inInnings) startSection(_Section.bowling, line);
        continue;
      }
      if (_battingHeader.hasMatch(line)) {
        if (inInnings) startSection(_Section.batting, line);
        continue;
      }
    }
    if (section == _Section.none) continue;
    if (readingHeadings && _isLabelLine(line)) {
      columns.addLine(line);
      continue;
    }
    readingHeadings = false;

    for (final tok in tokens) {
      if (_number.hasMatch(tok)) {
        if (words.isEmpty) continue; // row number ("No" column)
        numbers.add(tok);
        if (numbers.length == columns.count) endRow();
      } else {
        if (numbers.isNotEmpty) endRow();
        words.add(tok);
      }
    }
    // Without headings to count columns, a line of numbers ends a row.
    if (columns.count == null && numbers.isNotEmpty) endRow();
  }
  endRow();

  final dm = _date.firstMatch(text);
  final playedOn = dm == null
      ? null
      : DateTime(int.parse(dm.group(1)!), int.parse(dm.group(2)!),
          int.parse(dm.group(3)!));
  return ParsedScorecard(_mergeShortNames(byKey.values.toList()),
      teams: teams, playedOn: playedOn);
}

void _creditFielders(
    String dismissal, ScorecardFigures Function(String) fig) {
  final d = dismissal.trim();
  if (d.isEmpty) return;
  final cAndB = RegExp(r'^c\s*&\s*b\s+(.+)$', caseSensitive: false).firstMatch(d);
  if (cAndB != null) {
    fig(cAndB.group(1)!).catches++;
    return;
  }
  final caught =
      RegExp(r'^c\s+(.+?)\s+b\s+.+$', caseSensitive: false).firstMatch(d);
  if (caught != null) {
    final f = caught.group(1)!;
    if (!RegExp(r'^sub\b', caseSensitive: false).hasMatch(f)) fig(f).catches++;
    return;
  }
  final stumped =
      RegExp(r'^st\s+(.+?)\s+b\s+.+$', caseSensitive: false).firstMatch(d);
  if (stumped != null) {
    fig(stumped.group(1)!).stumpings++;
    return;
  }
  final runOut =
      RegExp(r'^run out\s*\(?([^)]*)\)?', caseSensitive: false).firstMatch(d);
  if (runOut != null) {
    final names = runOut.group(1)!.split(RegExp(r'\s*[/,]\s*|\s+&\s+'));
    // Credit the first fielder named (the one who effected the run out).
    final first = names
        .map((n) => cleanPlayerName(n))
        .firstWhere((n) => n.isNotEmpty, orElse: () => '');
    if (first.isNotEmpty) fig(first).runOuts++;
  }
}

/// Fielders are often written short ("Arjun", "R Menon"). Fold a short name
/// into the one full name of the same team it clearly refers to.
List<ScorecardFigures> _mergeShortNames(List<ScorecardFigures> all) {
  final result = <ScorecardFigures>[];
  final full = all.where((f) => f.batted || f.bowled).toList();
  for (final f in all) {
    if (f.batted || f.bowled) {
      result.add(f);
      continue;
    }
    final candidates = full
        .where((c) => c.team == f.team && namesRefer(f.name, c.name))
        .toList();
    if (candidates.length == 1) {
      candidates.single.absorb(f);
    } else {
      result.add(f);
    }
  }
  return result;
}

List<String> nameTokens(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .toList();

/// True when [short] plausibly refers to [full]: same name, one of its
/// words ("Arjun", "Nair"), or initial + surname ("A Nair").
bool namesRefer(String short, String full) {
  final s = nameTokens(short), f = nameTokens(full);
  if (s.isEmpty || f.isEmpty) return false;
  if (s.join(' ') == f.join(' ')) return true;
  if (s.length == 1) return f.contains(s.single);
  if (s.length == 2 && s.first.length == 1) {
    return f.first.startsWith(s.first) && f.last == s.last;
  }
  return false;
}
