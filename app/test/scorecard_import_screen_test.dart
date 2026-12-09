import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/core/providers.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/features/admin/scorecard_import_screen.dart';

void main() {
  testWidgets('pasted scorecard is matched to profiles for review',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final players = [
      const PlayerProfile(uid: 'rahul', name: 'Rahul Menon', email: 'r@trenser.com'),
      const PlayerProfile(uid: 'meera', name: 'Meera Pillai', email: 'm@trenser.com'),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [playersProvider.overrideWith((ref) => Stream.value(players))],
      child: const MaterialApp(home: ScorecardImportScreen()),
    ));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '''
Batsman R B 4s 6s SR
Rahul Menon c Ajay b Sanjay 54 40 5 2 135.00
Ajay Varma not out 20 15 1 1 133.33
Bowler O M R W
Meera Pillai 4 0 22 3
''');
    await tester.tap(find.text('Read text'));
    await tester.pump();
    expect(find.textContaining('Found 3 players, matched 2'), findsOneWidget);
    expect(find.text('TRENSIANS (2)'), findsOneWidget);
    expect(find.text('NOT MATCHED (1)'), findsOneWidget);
    expect(find.text('Save figures for 2 players'), findsOneWidget);
  });
}
