import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trenheroes/core/providers.dart';
import 'package:trenheroes/data/models.dart';
import 'package:trenheroes/features/admin/attendance_sheet_screen.dart';

void main() {
  testWidgets('attendance grid shows ticks and crosses, hides removed people', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const players = [
      PlayerProfile(
        uid: 'rahul',
        name: 'Rahul Menon',
        email: 'rahul@trenser.com',
      ),
      PlayerProfile(uid: 'ravi', name: 'Ravi K', email: 'ravi.k@gmail.com'),
      PlayerProfile(
        uid: 'left',
        name: 'Left Company',
        email: 'left@trenser.com',
      ),
      PlayerProfile(
        uid: 'gone',
        name: 'Removed Gmail',
        email: 'gone@gmail.com',
      ),
      PlayerProfile(uid: 'cap', name: 'Captain Gmail', email: 'cap@gmail.com'),
    ];
    final practices = [
      Practice(
        id: 'p2',
        title: 'Nets',
        venue: 'Ground',
        startsAt: DateTime(2026, 12, 13, 7),
        attended: const ['rahul', 'left'],
        attendanceTaken: true,
      ),
      Practice(
        id: 'p1',
        title: 'Nets',
        venue: 'Ground',
        startsAt: DateTime(2026, 12, 6, 7),
        attended: const ['rahul', 'ravi', 'cap'],
        attendanceTaken: true,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playersProvider.overrideWith((ref) => Stream.value(players)),
          pastPracticesProvider.overrideWith((ref) => Stream.value(practices)),
          blockedProvider.overrideWith(
            (ref) => Stream.value(['left@trenser.com']),
          ),
          membersProvider.overrideWith(
            (ref) => Stream.value([const Member(email: 'ravi.k@gmail.com')]),
          ),
          adminEmailsProvider.overrideWith(
            (ref) => Stream.value(['cap@gmail.com']),
          ),
        ],
        child: const MaterialApp(home: AttendanceSheetScreen()),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }

    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Ravi K'), findsOneWidget);
    expect(find.text('Captain Gmail'), findsOneWidget);
    expect(find.text('Left Company'), findsNothing);
    expect(find.text('Removed Gmail'), findsNothing);
    expect(find.text('13 Dec\nSun'), findsOneWidget);
    expect(find.bySemanticsLabel('Present'), findsNWidgets(4));
    expect(find.bySemanticsLabel('Absent'), findsNWidgets(2));
    expect(find.text('100%'), findsOneWidget);
  });
}
