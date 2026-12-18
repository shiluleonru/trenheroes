import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../practice/whos_coming_screen.dart';
import 'record_practice_screen.dart';

class AttendanceSheetScreen extends ConsumerWidget {
  const AttendanceSheetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final players = ref.watch(activePlayersProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RecordPracticeScreen())),
        icon: const Icon(Icons.playlist_add_check),
        label: const Text('Add missed practice'),
      ),
      body: ref.watch(pastPracticesProvider).view((practices) {
        final rows = [
          for (final p in players) (p, attendancePercent(p.uid, practices)),
        ]..sort((a, b) => (b.$2 ?? -1).compareTo(a.$2 ?? -1));
        final taken = practices.where((p) => p.attendanceTaken).length;
        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            SectionTitle('Players · $taken practices counted'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: _AttendanceGrid(
                rows: rows,
                practices: [
                  for (final pr in practices)
                    if (pr.attendanceTaken) pr,
                ],
              ),
            ),
            const SectionTitle('Past practices'),
            for (final pr in practices)
              Card(
                child: ListTile(
                  title: Text(DateFormat('EEE, d MMM').format(pr.startsAt)),
                  subtitle: Text(
                    pr.attendanceTaken
                        ? '${pr.attended.length} attended'
                        : 'Attendance not marked',
                  ),
                  trailing: Icon(
                    pr.attendanceTaken ? Icons.check_circle : Icons.edit_note,
                    color: BrandColors.primary,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WhosComingScreen(practice: pr),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// Player-by-date grid: names and % stay fixed on the left, practice dates
/// (newest first) scroll sideways, each cell a green tick or red cross.
class _AttendanceGrid extends StatelessWidget {
  const _AttendanceGrid({required this.rows, required this.practices});

  final List<(PlayerProfile, double?)> rows;
  final List<Practice> practices;

  static const _rowHeight = 52.0;
  static const _headerHeight = 48.0;
  static const _cellWidth = 52.0;
  static const _present = Color(0xFF1E9E4A);
  static const _absent = Color(0xFFD93025);

  @override
  Widget build(BuildContext context) {
    final divider = BorderSide(color: BrandColors.navy.withValues(alpha: 0.08));
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: BrandColors.navy.withValues(alpha: 0.7),
    );

    Widget fixed = SizedBox(
      width: 190,
      child: Column(
        children: [
          Container(
            height: _headerHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(border: Border(bottom: divider)),
            child: Row(
              children: [
                Expanded(child: Text('PLAYER', style: headerStyle)),
                Text('%', style: headerStyle),
              ],
            ),
          ),
          for (final (p, pct) in rows)
            Container(
              height: _rowHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(border: Border(bottom: divider)),
              child: Row(
                children: [
                  PlayerAvatar(p, radius: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    pct == null ? '–' : '${pct.round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: (pct ?? 0) >= 75
                          ? BrandColors.primary
                          : BrandColors.navy.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    if (practices.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          fixed,
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Dates appear here once attendance is marked.'),
          ),
        ],
      );
    }

    final dates = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        children: [
          Row(
            children: [
              for (final pr in practices)
                Container(
                  width: _cellWidth,
                  height: _headerHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(border: Border(bottom: divider)),
                  child: Text(
                    '${DateFormat('d MMM').format(pr.startsAt)}\n'
                    '${DateFormat('EEE').format(pr.startsAt)}',
                    textAlign: TextAlign.center,
                    style: headerStyle,
                  ),
                ),
            ],
          ),
          for (final (p, _) in rows)
            Row(
              children: [
                for (final pr in practices)
                  Container(
                    width: _cellWidth,
                    height: _rowHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border(bottom: divider)),
                    child: pr.attended.contains(p.uid)
                        ? const Icon(
                            Icons.check_circle,
                            color: _present,
                            size: 22,
                            semanticLabel: 'Present',
                          )
                        : const Icon(
                            Icons.cancel,
                            color: _absent,
                            size: 22,
                            semanticLabel: 'Absent',
                          ),
                  ),
              ],
            ),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fixed,
        Container(
          width: 1,
          height: _headerHeight + rows.length * _rowHeight,
          color: BrandColors.navy.withValues(alpha: 0.08),
        ),
        Expanded(child: dates),
      ],
    );
  }
}
