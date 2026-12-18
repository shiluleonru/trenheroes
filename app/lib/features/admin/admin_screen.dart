import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import 'attendance_sheet_screen.dart';
import 'grounds_screen.dart';
import 'members_screen.dart';
import 'match_stats_screen.dart';
import 'scorecard_import_screen.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(pendingRequestsProvider).value?.length ?? 0;
    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(title: const Text('Admin')),
      body: ListView(
        padding: const EdgeInsets.only(top: 8),
        children: [
          Card(
            child: ListTile(
              leading: Badge.count(
                count: waiting,
                isLabelVisible: waiting > 0,
                child: const Icon(
                  Icons.verified_user,
                  color: BrandColors.primary,
                ),
              ),
              title: const Text('Player access'),
              subtitle: Text(
                waiting > 0
                    ? '$waiting waiting for approval'
                    : 'Approve or remove who can sign in',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const MembersScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.place, color: BrandColors.primary),
              title: const Text('Grounds'),
              subtitle: const Text('Saved grounds with Google Maps links'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const GroundsScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check, color: BrandColors.primary),
              title: const Text('Attendance sheet'),
              subtitle: const Text(
                'Per-player attendance %, mark or add past practices',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const AttendanceSheetScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.upload_file,
                color: BrandColors.primary,
              ),
              title: const Text('Upload scorecard'),
              subtitle: const Text(
                'PDF or copied text. Fills in every Trensian\'s figures for you to check.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const ScorecardImportScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.scoreboard, color: BrandColors.primary),
              title: const Text('Enter one player\'s figures'),
              subtitle: const Text(
                'From the scorecard. Updates leaderboards and cheers.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const MatchStatsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
