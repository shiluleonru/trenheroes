import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/install_banner.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cheers_screen.dart';
import 'practice/practice_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenTab});
  final void Function(int tab) onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider).value;
    final practices = ref.watch(upcomingPracticesProvider);
    final cheers = ref.watch(cheersProvider).value ?? const [];
    final batting = ref.watch(leadersProvider('runs')).value ?? const [];
    final rank = me == null
        ? null
        : batting.indexWhere((p) => p.uid == me.uid && p.stats.runs > 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(me == null ? 'TrenHeroes' : 'Hi, ${me.name.split(' ').first}'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const InstallBanner(),
          const SectionTitle('Next practice'),
          practices.view((list) => list.isEmpty
              ? const Card(
                  child: ListTile(title: Text('No practice scheduled yet')))
              : PracticeCard(practice: list.first)),
          const SectionTitle('My season'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              StatTile(label: 'My runs', value: '${me?.stats.runs ?? 0}'),
              StatTile(label: 'My wickets', value: '${me?.stats.wickets ?? 0}'),
              StatTile(
                  label: 'Batting rank',
                  value: rank == null || rank < 0 ? '–' : '#${rank + 1}'),
            ]),
          ),
          SectionTitle('Latest cheer',
              trailing: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const CheersScreen())),
                child: const Text('See all cheers'),
              )),
          if (cheers.isEmpty)
            const Card(
                child: ListTile(
                    title: Text('Cheers appear here when a Trensian hits a milestone.')))
          else
            CheerCard(cheer: cheers.first),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => onOpenTab(2),
              icon: const Icon(Icons.leaderboard, color: BrandColors.primary),
              label: const Text('Open leaderboard'),
            ),
          ),
        ],
      ),
    );
  }
}
