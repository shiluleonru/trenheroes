import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/not_approved_screen.dart';
import 'auth/sign_in_screen.dart';
import 'core/providers.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'features/shell.dart';

class TrenHeroesApp extends StatelessWidget {
  const TrenHeroesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TrenHeroes',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const AuthGate(),
  );
}

/// Shows sign-in until someone signs in, then the app if their email is
/// approved, or a "not approved yet" screen if it isn't.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: ref.watch(authUserProvider).view((user) {
        if (user == null || user.email == null) return const SignInScreen();
        return ref
            .watch(hasAccessProvider)
            .view(
              (ok) => ok
                  ? _SignedIn(key: ValueKey(user.uid))
                  : NotApprovedScreen(key: ValueKey(user.uid), user: user),
            );
      }),
    );
  }
}

class _SignedIn extends ConsumerStatefulWidget {
  const _SignedIn({super.key});
  @override
  ConsumerState<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends ConsumerState<_SignedIn> {
  late final Future<void> _setup;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authUserProvider).value!;
    _setup = ref.read(repositoryProvider).ensureProfile(user);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _setup,
    builder: (context, snap) {
      if (snap.hasError) return ErrorView(snap.error!);
      if (snap.connectionState != ConnectionState.done) {
        return const LoadingView();
      }
      return const HomeShell();
    },
  );
}
