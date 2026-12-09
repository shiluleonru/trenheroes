import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/auth/sign_in_screen.dart';
import 'package:trenheroes/core/install_banner.dart';
import 'package:trenheroes/core/theme.dart';
import 'package:trenheroes/features/cheers_screen.dart';
import 'package:trenheroes/data/models.dart';

void main() {
  testWidgets('sign-in screen offers Google sign-in for Trenser accounts',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(theme: buildTheme(), home: const SignInScreen())));
    expect(find.text('TrenHeroes'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Use your @trenser.com account'), findsOneWidget);
  });

  testWidgets('cheer card uses the gold milestone accent', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CheerCard(
          cheer: Cheer(
              id: '1',
              uid: 'u',
              playerName: 'Rahul Menon',
              title: 'Rahul Menon hit his first 100',
              detail: '102 off 58 balls',
              createdAt: DateTime(2026, 12, 7)),
        ),
      ),
    ));
    expect(find.text('Rahul Menon hit his first 100'), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, BrandColors.gold);
  });

  testWidgets('install banner stays hidden outside the browser', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: InstallBanner())));
    expect(find.byKey(const Key('installBanner')), findsNothing);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('iPhone install steps explain Add to Home Screen', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: IosInstallSteps())));
    expect(find.text('Tap "Add to Home Screen"'), findsOneWidget);
  });
}
