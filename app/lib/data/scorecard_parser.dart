/// Reads a cricket scorecard (text pasted from, or extracted from a PDF of,
/// a CricHeroes or similar scorecard) into per-player figures.
///
/// It is deliberately tolerant: it looks for the usual batting row
/// (R B 4s 6s SR) and bowling row (O M R W ...) shapes, and credits catches,
/// run outs and stumpings from the dismissal text. A captain reviews
/// everything before it is saved.
library;

class ScorecardFigures {
  ScorecardFigures(this.name);

  /// Name as written on the scorecard.
  String name;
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

enum _Section { none, batting, bowling }

final _battingHeader =
    RegExp(r'\b(batsman|batsmen|batter|batters|batting)\b', caseSensitive: false);
final _bowlingHeader =
    RegExp(r'\b(bowler|bowlers|bowling)\b', caseSensitive: false);
final _sectionEnd = RegExp(
    r'^\s*(extras|total|fall of wickets|fow|did not bat|yet to bat|to bat|'
    r'partnerships?|match summary|result|player of the match)\b',
    caseSensitive: false);

// R B 4s 6s SR   (SR may be "-" or a decimal)
final _battingRow = RegExp(
    r'^(.*?)\s+(\d{1,3})\s+(\d{1,3})\s+(\d{1,2})\s+(\d{1,2})\s+(\d+(?:\.\d+)?|-)\s*$');
// O M R W, then optionally economy and dot/4s/6s/wide/no-ball columns
final _bowlingRow = RegExp(
    r'^(.*?)\s+(\d{1,2}(?:\.[0-5])?)\s+(\d{1,2})\s+(\d{1,3})\s+(\d{1,2})'
    r'(?:\s+\d+(?:\.\d+)?)?(?:\s+\d+){0,5}\s*$');
final _dismissalStart = RegExp(
    r"\b(not out|c\s*&\s*b|c\s+|st\s+|lbw|run out|b\s+|retired|hit wicket|"
    r'obstructing|absent hurt|handled)',
    caseSensitive: false);

String cleanPlayerName(String raw) => raw
    .replaceAll(RegExp(r'\((c|wk|c\s*&\s*wk|vc|sub)\)', caseSensitive: false), '')
    .replaceAll(RegExp(r'[†*‡]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class ParsedScorecard {
  ParsedScorecard(this.players);
  final List<ScorecardFigures> players;
}

ParsedScorecard parseScorecard(String text) {
  final byName = <String, ScorecardFigures>{};
  ScorecardFigures fig(String raw) {
    final name = cleanPlayerName(raw);
    return byName.putIfAbsent(name.toLowerCase(), () => ScorecardFigures(name));
  }

  var section = _Section.none;
  String? pendingName; // a name on its own line, before its numbers line

  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final line = rawLine.replaceAll('\t', ' ').trim();
    if (line.isEmpty) continue;

    final hasNumbers = RegExp(r'\d').hasMatch(line);
    final isRow = _battingRow.hasMatch(line) || _bowlingRow.hasMatch(line);
    if (!isRow && line.length < 80) {
      if (_bowlingHeader.hasMatch(line)) {
        section = _Section.bowling;
        pendingName = null;
        continue;
      }
      if (_battingHeader.hasMatch(line)) {
        section = _Section.batting;
        pendingName = null;
        continue;
      }
    }
    if (_sectionEnd.hasMatch(line)) {
      section = _Section.none;
      pendingName = null;
      continue;
    }

    if (section == _Section.batting) {
      final m = _battingRow.firstMatch(line);
      if (m == null) {
        // Name (and maybe dismissal) on its own line.
        if (!hasNumbers) pendingName = line;
        continue;
      }
      var lead = m.group(1)!.trim();
      String name, dismissal;
      final d = _dismissalStart.firstMatch(lead);
      if (d != null && d.start > 0) {
        name = lead.substring(0, d.start);
        dismissal = lead.substring(d.start);
      } else if (d != null && d.start == 0 && pendingName != null) {
        name = pendingName;
        dismissal = lead;
      } else if (pendingName != null && lead.isEmpty) {
        final pd = _dismissalStart.firstMatch(pendingName);
        name = pd != null && pd.start > 0
            ? pendingName.substring(0, pd.start)
            : pendingName;
        dismissal = pd != null ? pendingName.substring(pd.start) : '';
      } else {
        name = lead;
        dismissal = '';
      }
      pendingName = null;
      if (cleanPlayerName(name).isEmpty) continue;
      final f = fig(name);
      f.batted = true;
      f.runs = int.parse(m.group(2)!);
      f.balls = int.parse(m.group(3)!);
      f.notOut = RegExp(r'not out|retired', caseSensitive: false)
              .hasMatch(dismissal) ||
          name.contains('*');
      _creditFielders(dismissal, fig);
    } else if (section == _Section.bowling) {
      final m = _bowlingRow.firstMatch(line);
      if (m == null) {
        if (!hasNumbers) pendingName = line;
        continue;
      }
      var name = m.group(1)!.trim();
      if (name.isEmpty && pendingName != null) name = pendingName;
      pendingName = null;
      if (cleanPlayerName(name).isEmpty) continue;
      final f = fig(name);
      f.bowled = true;
      f.overs = double.parse(m.group(2)!);
      f.maidens = int.parse(m.group(3)!);
      f.runsConceded = int.parse(m.group(4)!);
      f.wickets = int.parse(m.group(5)!);
    }
  }

  return ParsedScorecard(_mergeShortNames(byName.values.toList()));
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
    final first = names.map((n) => n.trim()).firstWhere((n) => n.isNotEmpty,
        orElse: () => '');
    if (first.isNotEmpty) fig(first).runOuts++;
  }
}

/// Fielders are often written short ("Arjun", "R Menon"). Fold a short name
/// into the one full name on the card it clearly refers to.
List<ScorecardFigures> _mergeShortNames(List<ScorecardFigures> all) {
  final result = <ScorecardFigures>[];
  final full = all.where((f) => f.batted || f.bowled).toList();
  for (final f in all) {
    if (f.batted || f.bowled) {
      result.add(f);
      continue;
    }
    final candidates = full.where((c) => namesRefer(f.name, c.name)).toList();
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
    .replaceAll(RegExp(r"[^a-z\s]"), ' ')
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
