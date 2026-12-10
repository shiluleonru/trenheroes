import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../core/theme.dart';

/// Shown to someone signed in with a Google account that isn't approved yet.
/// Files a sign-up request for the admins, then waits: the app opens by
/// itself as soon as an admin approves. Firestore rules refuse them
/// everything meanwhile.
class NotApprovedScreen extends ConsumerStatefulWidget {
  const NotApprovedScreen({super.key, required this.user});
  final User user;

  @override
  ConsumerState<NotApprovedScreen> createState() => _NotApprovedScreenState();
}

class _NotApprovedScreenState extends ConsumerState<NotApprovedScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(repositoryProvider).requestAccess(widget.user).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final rejected =
        ref.watch(myAccessRequestProvider).value?.rejected ?? false;
    return NotApprovedView(email: widget.user.email!, rejected: rejected);
  }
}

class NotApprovedView extends ConsumerWidget {
  const NotApprovedView({
    super.key,
    required this.email,
    required this.rejected,
  });
  final String email;
  final bool rejected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [BrandColors.navy, BrandColors.primary],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Icon(
                rejected ? Icons.block : Icons.hourglass_top,
                size: 64,
                color: Colors.white,
              ),
              const SizedBox(height: 16),
              Text(
                rejected ? 'Not approved' : 'Waiting for approval',
                key: const Key('approvalTitle'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                rejected
                    ? 'A captain didn\'t approve this account. TrenHeroes is '
                          'for Trensians only. If that\'s a mistake, talk to a '
                          'captain.'
                    : 'TrenHeroes is for Trensians only. We\'ve asked the '
                          'captains to approve you. The app opens by itself '
                          'once they do.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              SelectableText(
                email,
                key: const Key('pendingEmail'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => ref.read(authServiceProvider).signOut(),
                child: const Text('Use a different Google account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
