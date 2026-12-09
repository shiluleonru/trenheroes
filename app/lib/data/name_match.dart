import 'models.dart';
import 'scorecard_parser.dart';

/// Score how well a scorecard name matches a TrenHeroes profile (0 to 1).
double nameMatchScore(String scorecardName, PlayerProfile p) {
  final s = nameTokens(scorecardName);
  if (s.isEmpty) return 0;
  var best = 0.0;
  for (final candidate in [p.name, ?p.scorecardName]) {
    final f = nameTokens(candidate);
    if (f.isEmpty) continue;
    double score = 0;
    if (s.join(' ') == f.join(' ')) {
      score = 1;
    } else if (s.toSet().containsAll(f) && f.toSet().containsAll(s)) {
      score = 0.95;
    } else if (s.length >= 2 &&
        s.first.length == 1 &&
        f.first.startsWith(s.first) &&
        f.last == s.last) {
      score = 0.85;
    } else if (s.length >= 2 && s.first == f.first && s.last == f.last) {
      score = 0.9; // middle names differ
    } else if (s.length == 1 && (f.first == s.single || f.last == s.single)) {
      score = 0.6;
    } else if (s.length >= 2 && f.length >= 2 && s.first == f.first &&
        s.last.isNotEmpty && f.last.startsWith(s.last[0])) {
      score = 0.5;
    }
    if (score > best) best = score;
  }
  return best;
}

/// Picks the profile a scorecard name most likely belongs to, or null when
/// no profile matches clearly (no match, or two equally good ones).
PlayerProfile? bestProfileMatch(
    String scorecardName, List<PlayerProfile> profiles) {
  PlayerProfile? best;
  var bestScore = 0.0;
  var tie = false;
  for (final p in profiles) {
    final score = nameMatchScore(scorecardName, p);
    if (score > bestScore) {
      best = p;
      bestScore = score;
      tie = false;
    } else if (score == bestScore && score > 0) {
      tie = true;
    }
  }
  if (best == null || tie || bestScore < 0.6) return null;
  return best;
}
