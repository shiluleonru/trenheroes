import 'package:cloud_firestore/cloud_firestore.dart';

int _int(Object? v) => v is num ? v.toInt() : 0;
String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;
DateTime _date(Object? v) =>
    v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);

/// Career totals. Written only by Cloud Functions from match stats.
class PlayerStats {
  const PlayerStats({
    this.matches = 0,
    this.runs = 0,
    this.ballsFaced = 0,
    this.highScore = 0,
    this.fifties = 0,
    this.hundreds = 0,
    this.wickets = 0,
    this.runsConceded = 0,
    this.bestWickets = 0,
    this.fiveWicketHauls = 0,
    this.catches = 0,
    this.runOuts = 0,
    this.stumpings = 0,
  });

  final int matches, runs, ballsFaced, highScore, fifties, hundreds;
  final int wickets, runsConceded, bestWickets, fiveWicketHauls;
  final int catches, runOuts, stumpings;

  int get dismissals => catches + runOuts + stumpings;

  double? get strikeRate => ballsFaced == 0 ? null : runs * 100 / ballsFaced;

  Map<String, int> toMap() => {
    'matches': matches,
    'runs': runs,
    'ballsFaced': ballsFaced,
    'highScore': highScore,
    'fifties': fifties,
    'hundreds': hundreds,
    'wickets': wickets,
    'runsConceded': runsConceded,
    'bestWickets': bestWickets,
    'fiveWicketHauls': fiveWicketHauls,
    'catches': catches,
    'runOuts': runOuts,
    'stumpings': stumpings,
    'dismissals': dismissals,
  };

  factory PlayerStats.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const PlayerStats();
    return PlayerStats(
      matches: _int(m['matches']),
      runs: _int(m['runs']),
      ballsFaced: _int(m['ballsFaced']),
      highScore: _int(m['highScore']),
      fifties: _int(m['fifties']),
      hundreds: _int(m['hundreds']),
      wickets: _int(m['wickets']),
      runsConceded: _int(m['runsConceded']),
      bestWickets: _int(m['bestWickets']),
      fiveWicketHauls: _int(m['fiveWicketHauls']),
      catches: _int(m['catches']),
      runOuts: _int(m['runOuts']),
      stumpings: _int(m['stumpings']),
    );
  }
}

class PlayerProfile {
  const PlayerProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.department,
    this.jersey,
    this.playingRole,
    this.battingStyle,
    this.bowlingStyle,
    this.cricHeroesUrl,
    this.scorecardName,
    this.stats = const PlayerStats(),
  });

  final String uid, name, email;
  final String? photoUrl, department, jersey;
  final String? playingRole, battingStyle, bowlingStyle, cricHeroesUrl;

  /// How the player's name appears on scorecards, if different.
  final String? scorecardName;
  final PlayerStats stats;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  String get roleLine =>
      [playingRole, battingStyle, bowlingStyle].whereType<String>().join(' · ');

  factory PlayerProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return PlayerProfile(
      uid: doc.id,
      name: _str(m['name']) ?? 'Trensian',
      email: _str(m['email']) ?? '',
      photoUrl: _str(m['photoUrl']),
      department: _str(m['department']),
      jersey: _str(m['jersey']),
      playingRole: _str(m['playingRole']),
      battingStyle: _str(m['battingStyle']),
      bowlingStyle: _str(m['bowlingStyle']),
      cricHeroesUrl: _str(m['cricHeroesUrl']),
      scorecardName: _str(m['scorecardName']),
      stats: PlayerStats.fromMap(m['stats'] as Map<String, dynamic>?),
    );
  }
}

enum RsvpStatus { going, cant }

class Practice {
  const Practice({
    required this.id,
    required this.title,
    required this.venue,
    required this.startsAt,
    this.mapsUrl,
    this.attended = const [],
    this.attendanceTaken = false,
  });

  final String id, title, venue;

  /// Google Maps link of the ground, if one was saved.
  final String? mapsUrl;
  final DateTime startsAt;
  final List<String> attended;
  final bool attendanceTaken;

  factory Practice.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Practice(
      id: doc.id,
      title: _str(m['title']) ?? 'Practice',
      venue: _str(m['venue']) ?? '',
      mapsUrl: _str(m['mapsUrl']),
      startsAt: _date(m['startsAt']),
      attended: List<String>.from(m['attended'] as List? ?? const []),
      attendanceTaken: m['attendanceTaken'] == true,
    );
  }
}

/// A cricket ground saved by an admin, with its Google Maps link.
class Ground {
  const Ground({required this.id, required this.name, required this.mapsUrl});
  final String id, name, mapsUrl;

  factory Ground.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Ground(
      id: doc.id,
      name: _str(m['name']) ?? 'Ground',
      mapsUrl: _str(m['mapsUrl']) ?? '',
    );
  }
}

/// An email on the approved list (`members/{email}`).
class Member {
  const Member({required this.email, this.name});
  final String email;
  final String? name;

  factory Member.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Member(email: doc.id, name: _str((doc.data() ?? const {})['name']));
}

/// Someone who signed in but isn't approved yet (`accessRequests/{email}`).
class AccessRequest {
  const AccessRequest({
    required this.email,
    required this.name,
    this.photoUrl,
    required this.rejected,
    this.requestedAt,
  });
  final String email, name;
  final String? photoUrl;
  final bool rejected;
  final DateTime? requestedAt;

  factory AccessRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    final at = m['requestedAt'];
    return AccessRequest(
      email: doc.id,
      name: _str(m['name']) ?? doc.id,
      photoUrl: _str(m['photoUrl']),
      rejected: m['status'] == 'rejected',
      requestedAt: at is Timestamp ? at.toDate() : null,
    );
  }
}

class Cheer {
  const Cheer({
    required this.id,
    required this.uid,
    required this.playerName,
    required this.title,
    required this.detail,
    required this.createdAt,
  });

  final String id, uid, playerName, title, detail;
  final DateTime createdAt;

  factory Cheer.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Cheer(
      id: doc.id,
      uid: _str(m['uid']) ?? '',
      playerName: _str(m['playerName']) ?? '',
      title: _str(m['title']) ?? '',
      detail: _str(m['detail']) ?? '',
      createdAt: _date(m['createdAt']),
    );
  }
}

/// One player's figures in one match, entered by a captain/admin.
class MatchStatEntry {
  const MatchStatEntry({
    this.id = '',
    required this.uid,
    required this.matchName,
    required this.playedOn,
    this.runs = 0,
    this.balls = 0,
    this.notOut = false,
    this.wickets = 0,
    this.runsConceded = 0,
    this.overs = 0,
    this.catches = 0,
    this.runOuts = 0,
    this.stumpings = 0,
  });

  /// Firestore document id; empty until saved.
  final String id;
  final String uid, matchName;
  final DateTime playedOn;
  final int runs, balls, wickets, runsConceded, catches, runOuts, stumpings;
  final double overs;
  final bool notOut;

  factory MatchStatEntry.fromMap(
    Map<String, dynamic> m, {
    String id = '',
  }) => MatchStatEntry(
    id: id,
    uid: _str(m['uid']) ?? '',
    matchName: _str(m['matchName']) ?? '',
    playedOn: _date(m['playedOn']),
    runs: _int(m['runs']),
    balls: _int(m['balls']),
    notOut: m['notOut'] == true,
    wickets: _int(m['wickets']),
    runsConceded: _int(m['runsConceded']),
    overs: (m['overs'] as num?)?.toDouble() ?? 0,
    catches: _int(m['catches']),
    runOuts: _int(m['runOuts']),
    stumpings: _int(m['stumpings']),
  );

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'matchName': matchName,
    'playedOn': Timestamp.fromDate(playedOn),
    'runs': runs,
    'balls': balls,
    'notOut': notOut,
    'wickets': wickets,
    'runsConceded': runsConceded,
    'overs': overs,
    'catches': catches,
    'runOuts': runOuts,
    'stumpings': stumpings,
  };
}

/// Attendance percentage for [uid] across practices where attendance was taken.
double? attendancePercent(String uid, Iterable<Practice> practices) {
  final taken = practices.where((p) => p.attendanceTaken).toList();
  if (taken.isEmpty) return null;
  final present = taken.where((p) => p.attended.contains(uid)).length;
  return present * 100 / taken.length;
}
