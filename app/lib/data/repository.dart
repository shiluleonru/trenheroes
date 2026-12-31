import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../auth/domain.dart';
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
    final name = (user.displayName ?? '').trim();
    await ref.set({
      'name': name.isEmpty
          ? user.email!.split('@').first
          : name.substring(0, name.length.clamp(0, 80)),
      'email': user.email!.toLowerCase(),
      'photoUrl': googlePhotoUrl(user.photoURL),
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

  /// All admin emails. Admin-only read (rules); fails for others.
  Stream<List<String>> watchAdmins() => _db
      .collection('admins')
      .snapshots()
      .map((q) => q.docs.map((d) => d.id).toList());

  /// Live: whether this email may use the app. False while the email is on
  /// the blocked list. Otherwise true for a Trenser Workspace account or an
  /// admin, and for others follows the approved list (`members/`), so an
  /// approval lets the person in without reloading. Rules check the same
  /// things.
  Stream<bool> watchAccess(String email) {
    final e = email.toLowerCase();
    return _switchMap(
      _blocked.doc(e).snapshots(),
      (b) => b.exists ? Stream.value(false) : _watchAllowed(e),
    );
  }

  Stream<bool> _watchAllowed(String e) async* {
    if (isTrenserEmail(e) || await isAdmin(e)) {
      yield true;
      return;
    }
    yield* _db.collection('members').doc(e).snapshots().map((d) => d.exists);
  }

  // ---- Access requests ----

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('accessRequests');

  /// Files a sign-up request for this account, once.
  Future<void> requestAccess(User user) async {
    final ref = _requests.doc(user.email!.toLowerCase());
    if ((await ref.get()).exists) return;
    final name = (user.displayName ?? '').trim();
    await ref.set({
      'name': name.isEmpty
          ? user.email!.split('@').first
          : name.substring(0, name.length.clamp(0, 80)),
      'uid': user.uid,
      'photoUrl': googlePhotoUrl(user.photoURL),
      'status': 'pending',
      'requestedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<AccessRequest?> watchMyRequest(String email) => _requests
      .doc(email.toLowerCase())
      .snapshots()
      .map((d) => d.exists ? AccessRequest.fromDoc(d) : null);

  Stream<List<AccessRequest>> watchPendingRequests() => _requests
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map(
        (q) => q.docs.map(AccessRequest.fromDoc).toList()
          ..sort(
            (a, b) => (a.requestedAt ?? DateTime(0)).compareTo(
              b.requestedAt ?? DateTime(0),
            ),
          ),
      );

  /// Adds the person to the approved list and clears their request (and
  /// any block on the email, since an admin has chosen to let them in).
  Future<void> approveRequest(AccessRequest r, String adminEmail) {
    final batch = _db.batch();
    batch.delete(_blocked.doc(r.email));
    batch.set(_db.collection('members').doc(r.email), {
      'name': r.name.substring(0, r.name.length.clamp(0, 60)),
      'addedBy': adminEmail.toLowerCase(),
      'addedAt': FieldValue.serverTimestamp(),
    });
    batch.delete(_requests.doc(r.email));
    return batch.commit();
  }

  Future<void> rejectRequest(String email) =>
      _requests.doc(email).update({'status': 'rejected'});

  // ---- Approved list ----

  Stream<List<Member>> watchMembers() => _db
      .collection('members')
      .snapshots()
      .map(
        (q) => q.docs.map(Member.fromDoc).toList()
          ..sort(
            (a, b) => (a.name ?? a.email).toLowerCase().compareTo(
              (b.name ?? b.email).toLowerCase(),
            ),
          ),
      );

  /// [email] must already be normalized (see normalizeEmail). Also lifts
  /// any block on the email.
  Future<void> addMember(String email, String? name, String addedBy) =>
      (_db.batch()
            ..delete(_blocked.doc(email))
            ..set(_db.collection('members').doc(email), {
              if (name != null && name.isNotEmpty) 'name': name,
              'addedBy': addedBy.toLowerCase(),
              'addedAt': FieldValue.serverTimestamp(),
            }))
          .commit();

  Future<void> removeMember(String email) =>
      _db.collection('members').doc(email).delete();

  // ---- Blocked list ----
  // Shuts an email out completely, @trenser.com and admins included (rules
  // check `blocked/{email}` first). Used when someone leaves Trenser.

  CollectionReference<Map<String, dynamic>> get _blocked =>
      _db.collection('blocked');

  Stream<List<String>> watchBlocked() =>
      _blocked.snapshots().map((q) => q.docs.map((d) => d.id).toList()..sort());

  /// Blocks [email] (already normalized) and removes it from the approved
  /// list, in one step.
  Future<void> blockEmail(String email, String blockedBy) =>
      (_db.batch()
            ..set(_blocked.doc(email), {
              'blockedBy': blockedBy.toLowerCase(),
              'blockedAt': FieldValue.serverTimestamp(),
            })
            ..delete(_db.collection('members').doc(email)))
          .commit();

  Future<void> unblockEmail(String email) => _blocked.doc(email).delete();

  // ---- Leaderboards ----

  Stream<List<PlayerProfile>> watchLeaders(
    String statField, {
    int limit = 50,
  }) => _users
      .orderBy('stats.$statField', descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => q.docs.map(PlayerProfile.fromDoc).toList());

  // ---- Practices, RSVP, attendance ----

  Stream<List<Practice>> watchUpcomingPractices() => _practices
      .where(
        'startsAt',
        isGreaterThan: Timestamp.fromDate(
          DateTime.now().subtract(const Duration(hours: 3)),
        ),
      )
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
  }) => _practices.add({
    'title': title,
    'venue': venue,
    'mapsUrl': mapsUrl,
    'startsAt': Timestamp.fromDate(startsAt),
    'createdBy': createdBy,
    'attended': <String>[],
    'attendanceTaken': false,
    'createdAt': FieldValue.serverTimestamp(),
  });

  /// Records a practice that happened but was never scheduled in the app,
  /// with attendance already marked, so it counts in the attendance sheet
  /// straight away. Rules allow practice writes for admins only.
  Future<void> recordPastPractice({
    required String title,
    required String venue,
    String? mapsUrl,
    required DateTime startsAt,
    required String createdBy,
    required Set<String> attended,
  }) => _practices.add({
    'title': title,
    'venue': venue,
    'mapsUrl': mapsUrl,
    'startsAt': Timestamp.fromDate(startsAt),
    'createdBy': createdBy,
    'attended': attended.toList(),
    'attendanceTaken': true,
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

  /// Deletes a practice with its RSVPs. Firestore doesn't remove
  /// subcollections with their parent, so the RSVPs go in the same batch.
  /// Attendance is stored on the practice itself, so it goes too. Rules
  /// allow this only for admins.
  Future<void> deletePractice(String practiceId) async {
    final practice = _practices.doc(practiceId);
    final rsvps = await practice.collection('rsvps').get();
    // A batch holds up to 500 writes; one is the practice itself.
    for (var i = 0; i < rsvps.docs.length; i += 499) {
      final batch = _db.batch();
      for (final d in rsvps.docs.skip(i).take(499)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await practice.delete();
  }

  Stream<Map<String, RsvpStatus>> watchRsvps(String practiceId) => _practices
      .doc(practiceId)
      .collection('rsvps')
      .snapshots()
      .map(
        (q) => {
          for (final d in q.docs)
            if (d.data()['status'] == 'going' || d.data()['status'] == 'cant')
              d.id: RsvpStatus.values.byName(d.data()['status'] as String),
        },
      );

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
    MatchStatEntry entry,
    String enteredBy,
  ) async {
    await _db.collection('matchStats').add({
      ...entry.toMap(),
      'enteredBy': enteredBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return _refreshStats(entry.uid, latest: entry);
  }

  /// Corrects saved match figures and brings the player's totals into step.
  Future<List<Milestone>> updateMatchStat(
    MatchStatEntry entry,
    String editedBy,
  ) async {
    await _db.collection('matchStats').doc(entry.id).update({
      ...entry.toMap(),
      'editedBy': editedBy,
      'editedAt': FieldValue.serverTimestamp(),
    });
    return _refreshStats(entry.uid, latest: entry);
  }

  /// Removes one match from a player and brings their totals into step.
  Future<void> deleteMatchStat(MatchStatEntry entry) async {
    await _db.collection('matchStats').doc(entry.id).delete();
    await _refreshStats(entry.uid);
  }

  /// Recalculates a player's totals from the matches saved for them.
  Future<void> recalculateStats(String uid) => _refreshStats(uid);

  /// Rebuilds career stats from every saved match. Posts cheers for
  /// milestones [latest] reached and removes cheers that are no longer true.
  Future<List<Milestone>> _refreshStats(
    String uid, {
    MatchStatEntry? latest,
  }) async {
    final all = await _db
        .collection('matchStats')
        .where('uid', isEqualTo: uid)
        .get();
    final stats = computeStats(
      all.docs.map((d) => MatchStatEntry.fromMap(d.data())),
    );

    return _db.runTransaction((tx) async {
      final userRef = _users.doc(uid);
      final user = PlayerProfile.fromDoc(await tx.get(userRef));
      final milestones = latest == null
          ? const <Milestone>[]
          : milestonesCrossed(user.name, user.stats, stats, latest);
      final fresh = <(DocumentReference<Map<String, dynamic>>, Milestone)>[];
      for (final m in milestones) {
        final ref = _db.collection('cheers').doc('${uid}_${m.key}');
        if (!(await tx.get(ref)).exists) fresh.add((ref, m));
      }
      tx.update(userRef, {'stats': stats.toMap()});
      for (final key in milestonesUndone(user.stats, stats)) {
        tx.delete(_db.collection('cheers').doc('${uid}_$key'));
      }
      for (final (ref, m) in fresh) {
        tx.set(ref, {
          'uid': uid,
          'playerName': user.name,
          'title': m.title,
          'detail': m.detail,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return [for (final f in fresh) f.$2];
    });
  }

  /// One player's figures match by match, newest first. Sorted here rather
  /// than in the query, so no Firestore index is needed.
  Stream<List<MatchStatEntry>> watchPlayerMatches(String uid) => _db
      .collection('matchStats')
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map(
        (q) =>
            q.docs
                .map((d) => MatchStatEntry.fromMap(d.data(), id: d.id))
                .toList()
              ..sort((a, b) => b.playedOn.compareTo(a.playedOn)),
      );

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

/// Follows the latest stream that [f] makes from each [source] event,
/// dropping the previous one (like Rx switchMap).
Stream<T> _switchMap<S, T>(Stream<S> source, Stream<T> Function(S) f) {
  StreamSubscription<S>? outer;
  StreamSubscription<T>? inner;
  late final StreamController<T> out;
  out = StreamController<T>(
    onListen: () {
      outer = source.listen((s) {
        inner?.cancel();
        inner = f(s).listen(out.add, onError: out.addError);
      }, onError: out.addError);
    },
    onCancel: () async {
      await inner?.cancel();
      await outer?.cancel();
    },
  );
  return out.stream;
}
