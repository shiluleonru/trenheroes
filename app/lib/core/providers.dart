import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_service.dart';
import '../auth/domain.dart';
import '../data/models.dart';
import '../data/repository.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(FirebaseAuth.instance),
);

final repositoryProvider = Provider<Repository>(
  (ref) => Repository(FirebaseFirestore.instance),
);

final authUserProvider = StreamProvider<User?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// True when the signed-in user's email is in the Firestore `admins` list.
final isAdminProvider = FutureProvider<bool>((ref) async {
  final email = ref.watch(authUserProvider).value?.email;
  if (email == null) return false;
  return ref.watch(repositoryProvider).isAdmin(email);
});

/// Live: true when the signed-in user is allowed in (approved, admin, or
/// Trenser account). Flips to true as soon as an admin approves them.
final hasAccessProvider = StreamProvider<bool>((ref) {
  final email = ref.watch(authUserProvider).value?.email;
  if (email == null) return Stream.value(false);
  return ref.watch(repositoryProvider).watchAccess(email);
});

/// The signed-in user's own sign-up request, if any.
final myAccessRequestProvider = StreamProvider<AccessRequest?>((ref) {
  final email = ref.watch(authUserProvider).value?.email;
  if (email == null) return Stream.value(null);
  return ref.watch(repositoryProvider).watchMyRequest(email);
});

/// Sign-up requests waiting for an admin. Empty for non-admins.
final pendingRequestsProvider = StreamProvider<List<AccessRequest>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  if (!isAdmin) return Stream.value(const []);
  return ref.watch(repositoryProvider).watchPendingRequests();
});

/// Blocked emails. Empty for non-admins.
final blockedProvider = StreamProvider<List<String>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  if (!isAdmin) return Stream.value(const []);
  return ref.watch(repositoryProvider).watchBlocked();
});

final membersProvider = StreamProvider<List<Member>>(
  (ref) => ref.watch(repositoryProvider).watchMembers(),
);

final myProfileProvider = StreamProvider<PlayerProfile?>((ref) {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(repositoryProvider).watchProfile(user.uid);
});

final playersProvider = StreamProvider<List<PlayerProfile>>(
  (ref) => ref.watch(repositoryProvider).watchPlayers(),
);

/// Admin emails, for admins only. If the list can't be read (e.g. the
/// Firestore rules that allow it aren't published yet), falls back to the
/// signed-in admin alone.
final adminEmailsProvider = StreamProvider<List<String>>((ref) {
  final me = ref.watch(authUserProvider).value?.email?.toLowerCase();
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  final fallback = [if (me != null && isAdmin) me];
  if (!isAdmin) return Stream.value(fallback);
  return ref
      .watch(repositoryProvider)
      .watchAdmins()
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (_, _, sink) => sink.add(fallback),
        ),
      );
});

/// Players who still have access: not blocked, and a Trenser account, an
/// approved member or an admin (same test as the Firestore rules). Used by
/// the admin attendance views so removed people drop off. Uses admin-only
/// lists, so only for admin screens.
final activePlayersProvider = Provider<AsyncValue<List<PlayerProfile>>>((ref) {
  final players = ref.watch(playersProvider);
  final blocked = ref.watch(blockedProvider);
  final members = ref.watch(membersProvider);
  final admins = ref.watch(adminEmailsProvider);
  bool pending(AsyncValue<Object?> a) => !a.hasValue && !a.hasError;
  if (pending(blocked) || pending(members) || pending(admins)) {
    return const AsyncLoading();
  }
  final blockedSet = {...?blocked.value};
  final allowed = {
    for (final m in members.value ?? const <Member>[]) m.email,
    ...?admins.value,
  };
  return players.whenData(
    (all) => [
      for (final p in all)
        if (_hasAccess(p.email.toLowerCase(), blockedSet, allowed)) p,
    ],
  );
});

bool _hasAccess(String email, Set<String> blocked, Set<String> allowed) =>
    email.isNotEmpty &&
    !blocked.contains(email) &&
    (isTrenserEmail(email) || allowed.contains(email));

final upcomingPracticesProvider = StreamProvider<List<Practice>>(
  (ref) => ref.watch(repositoryProvider).watchUpcomingPractices(),
);

final pastPracticesProvider = StreamProvider<List<Practice>>(
  (ref) => ref.watch(repositoryProvider).watchPastPractices(),
);

final rsvpsProvider = StreamProvider.family<Map<String, RsvpStatus>, String>(
  (ref, practiceId) => ref.watch(repositoryProvider).watchRsvps(practiceId),
);

final leadersProvider = StreamProvider.family<List<PlayerProfile>, String>(
  (ref, field) => ref.watch(repositoryProvider).watchLeaders(field),
);

/// One player's match-by-match figures, loaded only while someone looks at them.
final playerMatchesProvider = StreamProvider.autoDispose
    .family<List<MatchStatEntry>, String>(
      (ref, uid) => ref.watch(repositoryProvider).watchPlayerMatches(uid),
    );

final cheersProvider = StreamProvider<List<Cheer>>(
  (ref) => ref.watch(repositoryProvider).watchCheers(),
);

final groundsProvider = StreamProvider<List<Ground>>(
  (ref) => ref.watch(repositoryProvider).watchGrounds(),
);
