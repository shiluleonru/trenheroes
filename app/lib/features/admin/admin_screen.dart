import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'attendance_sheet_screen.dart';
import 'match_stats_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(title: const Text('Admin')),
      body: ListView(padding: const EdgeInsets.only(top: 8), children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.fact_check, color: BrandColors.primary),
            title: const Text('Attendance sheet'),
            subtitle: const Text('Per-player attendance %, mark past practices'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const AttendanceSheetScreen()),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.scoreboard, color: BrandColors.primary),
            title: const Text('Enter match figures'),
            subtitle: const Text(
                'From the CricHeroes scorecard. Updates leaderboards and cheers.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const MatchStatsScreen()),
          ),
        ),
      ]),
    );
  }
}
