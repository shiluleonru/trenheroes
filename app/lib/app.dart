import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/domain.dart';
import 'auth/sign_in_screen.dart';
import 'core/messaging.dart';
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

/// Shows sign-in until a Trenser user is signed in, then the app.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: ref.watch(authUserProvider).view((user) {
        if (user == null || !isTrenserEmail(user.email)) {
          return const SignInScreen();
        }
        return _SignedIn(key: ValueKey(user.uid));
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
    final repo = ref.read(repositoryProvider);
    _setup = repo.ensureProfile(user).then((_) {
      // Push setup is best-effort; the app works without it.
      setUpMessaging(repo, user.uid).catchError((_) {});
    });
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
