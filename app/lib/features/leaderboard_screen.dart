import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/stats.dart';
import 'admin/match_stats_screen.dart';

class _Board {
  const _Board(
      this.label, this.field, this.value, this.detail, this.matchFigures);
  final String label, field;
  final int Function(PlayerStats s) value;
  final String Function(PlayerStats s) detail;

  /// One match's figures, e.g. runs(balls) '53*(40)'. Null when the player
  /// has nothing on this board for that match (such as did not bat).
  final String? Function(MatchStatEntry e) matchFigures;
}

final _boards = [
  _Board('Batting', 'runs', (s) => s.runs, (s) {
    final sr = s.strikeRate;
    return 'HS ${s.highScore} · ${s.fifties}×50 · ${s.hundreds}×100'
        '${sr == null ? '' : ' · SR ${sr.toStringAsFixed(1)}'}';
  }, (e) {
    if (e.runs == 0 && e.balls == 0 && !e.notOut) return null;
    return '${e.runs}${e.notOut ? '*' : ''}(${e.balls})';
  }),
  _Board('Bowling', 'wickets', (s) => s.wickets,
      (s) => 'Best ${s.bestWickets} wkts · ${s.runsConceded} runs conceded',
      (e) {
    if (e.wickets == 0 && e.runsConceded == 0 && e.overs == 0) return null;
    return '${e.wickets}/${e.runsConceded}(${formatOvers(e.overs)} ov)';
  }),
  _Board('Fielding', 'dismissals', (s) => s.dismissals,
      (s) => '${s.catches} ct · ${s.runOuts} ro · ${s.stumpings} st',
      (e) {
    final parts = [
      if (e.catches > 0) '${e.catches} ct',
      if (e.runOuts > 0) '${e.runOuts} ro',
      if (e.stumpings > 0) '${e.stumpings} st',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }),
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

class _BoardList extends ConsumerStatefulWidget {
  const _BoardList({required this.board});
  final _Board board;

  @override
  ConsumerState<_BoardList> createState() => _BoardListState();
}

class _BoardListState extends ConsumerState<_BoardList> {
  /// Players whose match-by-match list is open.
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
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
          final open = _open.contains(p.uid);
          return Card(
            key: ValueKey(p.uid),
            color: mine ? BrandColors.sky : null,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              initiallyExpanded: open,
              onExpansionChanged: (v) => setState(
                  () => v ? _open.add(p.uid) : _open.remove(p.uid)),
              shape: const Border(),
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
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('${board.value(p.stats)}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BrandColors.primary)),
                Icon(open ? Icons.expand_less : Icons.expand_more),
              ]),
              children: [_MatchList(player: p, board: board)],
            ),
          );
        },
      );
    });
  }
}

/// A player's figures in each match, newest first. Built (and so loaded)
/// only while the player's row is open. Admins can tap a match to correct it.
class _MatchList extends ConsumerWidget {
  const _MatchList({required this.player, required this.board});
  final PlayerProfile player;
  final _Board board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    return ref.watch(playerMatchesProvider(player.uid)).view((matches) {
      final sum = board.value(computeStats(matches));
      final total = board.value(player.stats);
      return Column(children: [
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('No matches entered yet.'),
          ),
        for (final m in matches) ...[
          const Divider(height: 1),
          _row(context, m, isAdmin),
        ],
        if (isAdmin && sum != total) ...[
          const Divider(height: 1),
          ListTile(
            dense: true,
            leading: const Icon(Icons.warning_amber),
            title: Text('These matches add up to $sum, but the total says '
                '$total. Correct a match above, or update the total.'),
            trailing: TextButton(
              onPressed: () => _updateTotal(context, ref),
              child: const Text('Update total'),
            ),
          ),
        ],
      ]);
    });
  }

  Future<void> _updateTotal(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(repositoryProvider).recalculateStats(player.uid);
      if (context.mounted) showSnack(context, 'Total updated.');
    } catch (e) {
      if (context.mounted) showSnack(context, 'Could not update: $e');
    }
  }

  Widget _row(BuildContext context, MatchStatEntry m, bool isAdmin) {
    final opponent = opponentOf(m.matchName);
    return InkWell(
      onTap: !isAdmin
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => MatchStatsScreen(entry: m))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(children: [
          Text(DateFormat('dd MMM yy').format(m.playedOn),
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                opponent != null
                    ? 'V $opponent'
                    : m.matchName.isEmpty
                        ? 'Match'
                        : m.matchName,
                style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 10),
          Text(board.matchFigures(m) ?? '–',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: BrandColors.primary)),
          if (isAdmin)
            const Icon(Icons.chevron_right, size: 20, color: Colors.black45),
        ]),
      ),
    );
  }
}
