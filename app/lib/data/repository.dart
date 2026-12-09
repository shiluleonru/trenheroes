import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

/// All Firestore access for the app. Security is enforced by
/// firebase/firestore.rules; this class only shapes the data.
class Repository {
  Repository(this._db, this._functions);

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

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
    };
    assert(fields.keys.every(editable.contains));
    return _users.doc(uid).update({
      for (final e in fields.entries) e.key: e.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveMessagingToken(String uid, String token) =>
      _users.doc(uid).collection('private').doc('messaging').set({
        'tokens': FieldValue.arrayUnion([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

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
    required DateTime startsAt,
    required String createdBy,
  }) =>
      _practices.add({
        'title': title,
        'venue': venue,
        'startsAt': Timestamp.fromDate(startsAt),
        'createdBy': createdBy,
        'attended': <String>[],
        'attendanceTaken': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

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

  /// Push reminder to players who have not replied (admin only, server-checked).
  Future<int> sendPracticeReminder(String practiceId) async {
    final res = await _functions
        .httpsCallable('sendPracticeReminder')
        .call<Map<String, dynamic>>({'practiceId': practiceId});
    return (res.data['sent'] as num?)?.toInt() ?? 0;
  }

  // ---- Match stats and cheers ----

  Future<void> addMatchStat(MatchStatEntry entry, String enteredBy) =>
      _db.collection('matchStats').add({
        ...entry.toMap(),
        'enteredBy': enteredBy,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<List<Cheer>> watchCheers({int limit = 30}) => _db
      .collection('cheers')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => q.docs.map(Cheer.fromDoc).toList());
}
