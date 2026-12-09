import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';
import 'stats.dart';

/// All Firestore access for the app. Security is enforced by
/// firebase/firestore.rules; this class only shapes the data.
class Repository {
  Repository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _practices =>
      _db.collection('practices');

  // ---- Profiles ----

  /// Creates the profile doc on first sign-in from the Google account.
  Future<void> ensureProfile(User user) async {
    final ref = _users.doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'name': user.displayName ?? user.email!.split('@').first,
      'email': user.email!.toLowerCase(),
      'photoUrl': user.photoURL,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<PlayerProfile?> watchProfile(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? PlayerProfile.fromDoc(d) : null);

  Stream<List<PlayerProfile>> watchPlayers() => _users
      .orderBy('name')
      .snapshots()
      .map((q) => q.docs.map(PlayerProfile.fromDoc).toList());

  /// Only these fields are user-editable (rules enforce the same list).
  Future<void> updateProfile(String uid, Map<String, String?> fields) {
    const editable = {
      'department',
      'jersey',
      'playingRole',
      'battingStyle',
      'bowlingStyle',
      'cricHeroesUrl',
      'scorecardName',
    };
    assert(fields.keys.every(editable.contains));
    return _users.doc(uid).update({
      for (final e in fields.entries) e.key: e.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admins (captains) are listed as docs `admins/{email}` in Firestore,
  /// added by hand in the Firebase console. Rules check the same list.
  Future<bool> isAdmin(String email) async =>
      (await _db.collection('admins').doc(email.toLowerCase()).get()).exists;

  // ---- Leaderboards ----

  Stream<List<PlayerProfile>> watchLeaders(String statField,
          {int limit = 50}) =>
      _users
          .orderBy('stats.$statField', descending: true)
          .limit(limit)
          .snapshots()
          .map((q) => q.docs.map(PlayerProfile.fromDoc).toList());

  // ---- Practices, RSVP, attendance ----

  Stream<List<Practice>> watchUpcomingPractices() => _practices
      .where('startsAt',
          isGreaterThan: Timestamp.fromDate(
              DateTime.now().subtract(const Duration(hours: 3))))
      .orderBy('startsAt')
      .snapshots()
      .map((q) => q.docs.map(Practice.fromDoc).toList());

  Stream<List<Practice>> watchPastPractices({int limit = 60}) => _practices
      .where('startsAt', isLessThan: Timestamp.now())
      .orderBy('startsAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => q.docs.map(Practice.fromDoc).toList());

  Future<void> createPractice({
    required String title,
    required String venue,
    String? mapsUrl,
    required DateTime startsAt,
    required String createdBy,
  }) =>
      _practices.add({
        'title': title,
        'venue': venue,
        'mapsUrl': mapsUrl,
        'startsAt': Timestamp.fromDate(startsAt),
        'createdBy': createdBy,
        'attended': <String>[],
        'attendanceTaken': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

  // ---- Grounds ----

  Stream<List<Ground>> watchGrounds() => _db
      .collection('grounds')
      .orderBy('name')
      .snapshots()
      .map((q) => q.docs.map(Ground.fromDoc).toList());

  Future<Ground> addGround(String name, String mapsUrl) async {
    final ref = await _db.collection('grounds').add({
      'name': name,
      'mapsUrl': mapsUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return Ground(id: ref.id, name: name, mapsUrl: mapsUrl);
  }

  Future<void> deleteGround(String id) =>
      _db.collection('grounds').doc(id).delete();

  Future<void> deletePractice(String practiceId) =>
      _practices.doc(practiceId).delete();

  Stream<Map<String, RsvpStatus>> watchRsvps(String practiceId) => _practices
      .doc(practiceId)
      .collection('rsvps')
      .snapshots()
      .map((q) => {
            for (final d in q.docs)
              if (d.data()['status'] == 'going' || d.data()['status'] == 'cant')
                d.id: RsvpStatus.values.byName(d.data()['status'] as String),
          });

  Future<void> setRsvp(String practiceId, String uid, RsvpStatus status) =>
      _practices.doc(practiceId).collection('rsvps').doc(uid).set({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> saveAttendance(String practiceId, Set<String> presentUids) =>
      _practices.doc(practiceId).update({
        'attended': presentUids.toList(),
        'attendanceTaken': true,
      });

  // ---- Match stats and cheers ----

  /// Saves one player's match figures, recalculates their career stats and
  /// creates cheers for any milestone reached. Runs in the admin's app
  /// because the free Spark plan has no Cloud Functions; rules allow these
  /// writes only for admins.
  Future<List<Milestone>> addMatchStat(
      MatchStatEntry entry, String enteredBy) async {
    await _db.collection('matchStats').add({
      ...entry.toMap(),
      'enteredBy': enteredBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final all = await _db
        .collection('matchStats')
        .where('uid', isEqualTo: entry.uid)
        .get();
    final stats =
        computeStats(all.docs.map((d) => MatchStatEntry.fromMap(d.data())));

    return _db.runTransaction((tx) async {
      final userRef = _users.doc(entry.uid);
      final user = PlayerProfile.fromDoc(await tx.get(userRef));
      final milestones =
          milestonesCrossed(user.name, user.stats, stats, entry);
      final fresh = <(DocumentReference<Map<String, dynamic>>, Milestone)>[];
      for (final m in milestones) {
        final ref = _db.collection('cheers').doc('${entry.uid}_${m.key}');
        if (!(await tx.get(ref)).exists) fresh.add((ref, m));
      }
      tx.update(userRef, {'stats': stats.toMap()});
      for (final (ref, m) in fresh) {
        tx.set(ref, {
          'uid': entry.uid,
          'playerName': user.name,
          'title': m.title,
          'detail': m.detail,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return [for (final f in fresh) f.$2];
    });
  }

  /// Remembers how [uid]'s name appears on scorecards (admin or the player).
  Future<void> setScorecardName(String uid, String name) =>
      _users.doc(uid).update({'scorecardName': name});

  Stream<List<Cheer>> watchCheers({int limit = 30}) => _db
      .collection('cheers')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => q.docs.map(Cheer.fromDoc).toList());
}
