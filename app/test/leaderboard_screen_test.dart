import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/core/providers.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/data/repository.dart';
import 'package:trenheroes/features/admin/match_stats_screen.dart';
import 'package:trenheroes/features/leaderboard_screen.dart';

class _FakeRepository implements Repository {
  final recalculated = <String>[];

  @override
  Future<void> recalculateStats(String uid) async => recalculated.add(uid);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _matches = [
  MatchStatEntry(
    id: 'm1',
    uid: 'rahul',
    matchName: 'Trenser Whites vs Avenue',
    playedOn: DateTime(2026, 12, 20),
    runs: 53,
    balls: 40,
    notOut: true,
  ),
  MatchStatEntry(
    id: 'm2',
    uid: 'rahul',
    matchName: 'Friendly at Kalady',
    playedOn: DateTime(2026, 12, 6),
    wickets: 2,
    runsConceded: 18,
    overs: 4,
    catches: 1,
    runOuts: 1,
  ),
];

Future<_FakeRepository> _pump(
  WidgetTester tester, {
  required bool admin,
  required int totalRuns,
}) async {
  final repo = _FakeRepository();
  final player = PlayerProfile(
    uid: 'rahul',
    name: 'Rahul Menon',
    email: 'r@trenser.com',
    stats: PlayerStats(matches: 2, runs: totalRuns, wickets: 2, catches: 3),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repo),
        authUserProvider.overrideWith((ref) => Stream.value(null)),
        isAdminProvider.overrideWith((ref) async => admin),
        playersProvider.overrideWith((ref) => Stream.value([player])),
        for (final f in ['runs', 'wickets', 'dismissals'])
          leadersProvider(f).overrideWith((ref) => Stream.value([player])),
        playerMatchesProvider(
          'rahul',
        ).overrideWith((ref) => Stream.value(_matches)),
      ],
      child: const MaterialApp(home: LeaderboardScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('players open a row to see figures match by match', (
    tester,
  ) async {
    await _pump(tester, admin: false, totalRuns: 60);
    expect(find.text('V Avenue'), findsNothing);

    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.text('V Avenue'), findsOneWidget);
    expect(find.text('20 Dec 26'), findsOneWidget);
    expect(find.text('53*(40)'), findsOneWidget);
    expect(find.text('Friendly at Kalady'), findsOneWidget);
    expect(find.text('–'), findsOneWidget); // Played, but did not bat.

    // Editing and the mismatch notice are for admins only.
    expect(find.text('Update total'), findsNothing);
    await tester.tap(find.text('V Avenue'));
    await tester.pumpAndSettle();
    expect(find.byType(MatchStatsScreen), findsNothing);

    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.text('V Avenue'), findsNothing);

    await tester.tap(find.text('Bowling'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.text('2/18(4 ov)'), findsOneWidget);
  });

  testWidgets('admins see a mismatch and can correct a match', (tester) async {
    final repo = await _pump(tester, admin: true, totalRuns: 60);
    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.textContaining('add up to 53'), findsOneWidget);
    await tester.tap(find.text('Update total'));
    await tester.pumpAndSettle();
    expect(repo.recalculated, ['rahul']);

    await tester.tap(find.text('V Avenue'));
    await tester.pumpAndSettle();
    expect(find.text('Edit match figures'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '53'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '40'), findsOneWidget);
  });

  testWidgets('fielding opens match by match and admins can correct it', (
    tester,
  ) async {
    await _pump(tester, admin: true, totalRuns: 53);
    await tester.tap(find.text('Fielding'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.text('1 ct · 1 ro'), findsOneWidget);
    expect(find.textContaining('add up to 2'), findsOneWidget);
    await tester.tap(find.text('1 ct · 1 ro'));
    await tester.pumpAndSettle();
    expect(find.text('Edit match figures'), findsOneWidget);
  });

  testWidgets('no mismatch notice when the total agrees', (tester) async {
    await _pump(tester, admin: true, totalRuns: 53);
    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();
    expect(find.text('Update total'), findsNothing);
  });
}
