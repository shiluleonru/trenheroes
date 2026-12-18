import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/core/providers.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/features/practice/whos_coming_screen.dart';

void main() {
  testWidgets('players see who is in and who cannot come, read-only', (
    tester,
  ) async {
    const players = [
      PlayerProfile(uid: 'rahul', name: 'Rahul Menon', email: 'r@trenser.com'),
      PlayerProfile(uid: 'ravi', name: 'Ravi K', email: 'ravi@gmail.com'),
      PlayerProfile(uid: 'anu', name: 'Anu S', email: 'anu@trenser.com'),
    ];
    final practice = Practice(
      id: 'p1',
      title: 'Nets',
      venue: 'Ground',
      startsAt: DateTime.now().add(const Duration(days: 2)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isAdminProvider.overrideWith((ref) async => false),
          playersProvider.overrideWith((ref) => Stream.value(players)),
          rsvpsProvider('p1').overrideWith(
            (ref) => Stream.value({
              'rahul': RsvpStatus.going,
              'ravi': RsvpStatus.cant,
            }),
          ),
        ],
        child: MaterialApp(home: WhosComingScreen(practice: practice)),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }

    expect(find.text('GOING (1)'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text("CAN'T COME (1)"), findsOneWidget);
    expect(find.text('Ravi K'), findsOneWidget);
    // Admin-only parts stay hidden.
    expect(find.textContaining('NO REPLY'), findsNothing);
    expect(find.text('Anu S'), findsNothing);
    expect(find.text('Copy reminder for no-replies'), findsNothing);
  });
}
