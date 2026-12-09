import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../practice/whos_coming_screen.dart';

class AttendanceSheetScreen extends ConsumerWidget {
  const AttendanceSheetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final players = ref.watch(playersProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: ref.watch(pastPracticesProvider).view((practices) {
        final rows = [
          for (final p in players) (p, attendancePercent(p.uid, practices))
        ]..sort((a, b) => (b.$2 ?? -1).compareTo(a.$2 ?? -1));
        final taken = practices.where((p) => p.attendanceTaken).length;
        return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          SectionTitle('Players · $taken practices counted'),
          Card(
            child: Column(children: [
              for (final (p, pct) in rows)
                ListTile(
                  leading: PlayerAvatar(p),
                  title: Text(p.name),
                  trailing: Text(pct == null ? '–' : '${pct.round()}%',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: (pct ?? 0) >= 75
                              ? BrandColors.primary
                              : BrandColors.navy.withValues(alpha: 0.6))),
                ),
            ]),
          ),
          const SectionTitle('Past practices'),
          for (final pr in practices)
            Card(
              child: ListTile(
                title: Text(DateFormat('EEE, d MMM').format(pr.startsAt)),
                subtitle: Text(pr.attendanceTaken
                    ? '${pr.attended.length} attended'
                    : 'Attendance not marked'),
                trailing: Icon(
                    pr.attendanceTaken ? Icons.check_circle : Icons.edit_note,
                    color: BrandColors.primary),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => WhosComingScreen(practice: pr))),
              ),
            ),
        ]);
      }),
    );
  }
}
