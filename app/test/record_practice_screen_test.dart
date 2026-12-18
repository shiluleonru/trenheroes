import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/core/providers.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/data/repository.dart';
import 'package:trenheroes/features/admin/record_practice_screen.dart';

class _FakeUser implements User {
  @override
  String get uid => 'cap';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepository implements Repository {
  Map<String, Object?>? saved;

  @override
  Future<void> recordPastPractice({
    required String title,
    required String venue,
    String? mapsUrl,
    required DateTime startsAt,
    required String createdBy,
    required Set<String> attended,
  }) async {
    saved = {
      'title': title,
      'venue': venue,
      'startsAt': startsAt,
      'createdBy': createdBy,
      'attended': attended,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('default date is the last Saturday morning, never in the future', () {
    // Friday 18 Dec 2026 -> Saturday 12 Dec.
    expect(
      lastSaturdayMorning(DateTime(2026, 12, 18, 22)),
      DateTime(2026, 12, 12, 6, 30),
    );
    // Saturday before 6:30 -> the Saturday a week earlier.
    expect(
      lastSaturdayMorning(DateTime(2026, 12, 19, 6)),
      DateTime(2026, 12, 12, 6, 30),
    );
    // Saturday after 6:30 -> that same morning.
    expect(
      lastSaturdayMorning(DateTime(2026, 12, 19, 9)),
      DateTime(2026, 12, 19, 6, 30),
    );
  });

  testWidgets('admin ticks who came and saves the missed practice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const players = [
      PlayerProfile(
        uid: 'rahul',
        name: 'Rahul Menon',
        email: 'rahul@trenser.com',
      ),
      PlayerProfile(uid: 'ravi', name: 'Ravi K', email: 'ravi.k@gmail.com'),
      PlayerProfile(uid: 'cap', name: 'Captain Gmail', email: 'cap@gmail.com'),
    ];
    final repo = _FakeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          authUserProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          groundsProvider.overrideWith(
            (ref) => Stream.value(const [
              Ground(
                id: 'g1',
                name: 'Kakkanad Turf',
                mapsUrl: 'https://maps.app.goo.gl/x',
              ),
            ]),
          ),
          playersProvider.overrideWith((ref) => Stream.value(players)),
          blockedProvider.overrideWith((ref) => Stream.value(<String>[])),
          membersProvider.overrideWith(
            (ref) => Stream.value([const Member(email: 'ravi.k@gmail.com')]),
          ),
          adminEmailsProvider.overrideWith(
            (ref) => Stream.value(['cap@gmail.com']),
          ),
        ],
        child: const MaterialApp(home: RecordPracticeScreen()),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }

    expect(find.text('WHO ATTENDED (0)'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);

    // Nothing ticked: refuses to save.
    await tester.tap(find.text('Save practice and attendance'));
    await tester.pump();
    expect(repo.saved, isNull);
    expect(find.text('Tick at least one player who attended.'), findsOneWidget);

    await tester.tap(find.text('Rahul Menon'));
    await tester.tap(find.text('Captain Gmail'));
    await tester.pump();
    expect(find.text('WHO ATTENDED (2)'), findsOneWidget);

    await tester.tap(find.text('Save practice and attendance'));
    await tester.pump();
    expect(repo.saved!['attended'], {'rahul', 'cap'});
    expect(repo.saved!['createdBy'], 'cap');
    expect(
      (repo.saved!['startsAt'] as DateTime).isBefore(DateTime.now()),
      isTrue,
    );
  });
}
