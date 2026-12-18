import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_service.dart';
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

final cheersProvider = StreamProvider<List<Cheer>>(
  (ref) => ref.watch(repositoryProvider).watchCheers(),
);

final groundsProvider = StreamProvider<List<Ground>>(
  (ref) => ref.watch(repositoryProvider).watchGrounds(),
);
