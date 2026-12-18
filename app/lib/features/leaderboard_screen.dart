import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/models.dart';

class _Board {
  const _Board(this.label, this.field, this.value, this.detail);
  final String label, field;
  final int Function(PlayerStats s) value;
  final String Function(PlayerStats s) detail;
}

final _boards = [
  _Board('Batting', 'runs', (s) => s.runs, (s) {
    final sr = s.strikeRate;
    return 'HS ${s.highScore} · ${s.fifties}×50 · ${s.hundreds}×100'
        '${sr == null ? '' : ' · SR ${sr.toStringAsFixed(1)}'}';
  }),
  _Board('Bowling', 'wickets', (s) => s.wickets,
      (s) => 'Best ${s.bestWickets} wkts · ${s.runsConceded} runs conceded'),
  _Board('Fielding', 'dismissals', (s) => s.dismissals,
      (s) => '${s.catches} ct · ${s.runOuts} ro · ${s.stumpings} st'),
];

String _played(int n) => n == 1 ? '1 match' : '$n matches';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: _boards.length,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Leaderboard'),
            bottom: TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: [for (final b in _boards) Tab(text: b.label)],
            ),
          ),
          body: TabBarView(
              children: [for (final b in _boards) _BoardList(board: b)]),
        ),
      );
}

class _BoardList extends ConsumerWidget {
  const _BoardList({required this.board});
  final _Board board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myUid = ref.watch(authUserProvider).value?.uid;
    return ref.watch(leadersProvider(board.field)).view((players) {
      final ranked = players.where((p) => board.value(p.stats) > 0).toList();
      if (ranked.isEmpty) {
        return const Center(child: Text('No figures entered yet.'));
      }
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: ranked.length,
        itemBuilder: (context, i) {
          final p = ranked[i];
          final mine = p.uid == myUid;
          return Card(
            color: mine ? BrandColors.sky : null,
            child: ListTile(
              leading: Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 28,
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BrandColors.navy)),
                ),
                PlayerAvatar(p),
              ]),
              title: Text(p.name),
              subtitle: Text(
                  '${_played(p.stats.matches)} · ${board.detail(p.stats)}'),
              trailing: Text('${board.value(p.stats)}',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: BrandColors.primary)),
            ),
          );
        },
      );
    });
  }
}
