import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/models.dart';

class CheersScreen extends ConsumerWidget {
  const CheersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Cheers')),
        body: ref.watch(cheersProvider).view((cheers) => cheers.isEmpty
            ? const Center(child: Text('No milestones yet. Go get one!'))
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [for (final c in cheers) CheerCard(cheer: c)],
              )),
      );
}

/// Milestone cheer. Gold is used only here, per the brand rules.
class CheerCard extends StatelessWidget {
  const CheerCard({super.key, required this.cheer});
  final Cheer cheer;

  @override
  Widget build(BuildContext context) => Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BrandColors.gold, width: 1.5),
        ),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: BrandColors.gold,
            child: Icon(Icons.emoji_events, color: BrandColors.navy),
          ),
          title: Text(cheer.title,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${cheer.detail} · ${DateFormat('d MMM').format(cheer.createdAt)}'),
        ),
      );
}
