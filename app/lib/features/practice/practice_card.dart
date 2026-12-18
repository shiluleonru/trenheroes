import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/maps.dart';
import '../../data/models.dart';
import '../admin/grounds_screen.dart';
import 'whos_coming_screen.dart';

final practiceDateFormat = DateFormat('EEE, d MMM · h:mm a');

class PracticeCard extends ConsumerWidget {
  const PracticeCard({super.key, required this.practice});
  final Practice practice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authUserProvider).value?.uid;
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final rsvps = ref.watch(rsvpsProvider(practice.id)).value ?? const {};
    final mine = uid == null ? null : rsvps[uid];
    final going = rsvps.values.where((s) => s == RsvpStatus.going).length;

    Future<void> answer(RsvpStatus status) async {
      try {
        await ref.read(repositoryProvider).setRsvp(practice.id, uid!, status);
      } catch (e) {
        if (context.mounted) showSnack(context, 'Could not save RSVP: $e');
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(practiceDateFormat.format(practice.startsAt),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: BrandColors.navy)),
            const SizedBox(height: 4),
            Text([practice.venue, practice.title]
                .where((s) => s.isNotEmpty)
                .join(' · ')),
            const SizedBox(height: 4),
            Text('$going going',
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: mine == RsvpStatus.going
                    ? FilledButton.icon(
                        key: const Key('rsvpGoing'),
                        onPressed: () => answer(RsvpStatus.going),
                        icon: const Icon(Icons.check),
                        label: const Text("I'm in"))
                    : OutlinedButton(
                        key: const Key('rsvpGoing'),
                        onPressed: () => answer(RsvpStatus.going),
                        child: const Text("I'm in")),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: mine == RsvpStatus.cant
                    ? FilledButton.tonal(
                        key: const Key('rsvpCant'),
                        onPressed: () => answer(RsvpStatus.cant),
                        child: const Text("Can't make it"))
                    : OutlinedButton(
                        key: const Key('rsvpCant'),
                        onPressed: () => answer(RsvpStatus.cant),
                        child: const Text("Can't make it")),
              ),
            ]),
            Row(children: [
              if (practice.mapsUrl != null || practice.venue.isNotEmpty)
                TextButton.icon(
                  key: const Key('directions'),
                  onPressed: () => openMaps(
                      practice.mapsUrl ?? mapsSearchUrl(practice.venue)),
                  icon: const Icon(Icons.directions),
                  label: const Text('Directions'),
                ),
              const Spacer(),
              if (isAdmin)
                IconButton(
                  key: const Key('deletePractice'),
                  tooltip: 'Delete practice',
                  onPressed: () => confirmDeletePractice(context, ref, practice),
                  icon: const Icon(Icons.delete_outline),
                ),
              TextButton.icon(
                  key: const Key('whosComing'),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => WhosComingScreen(practice: practice))),
                  icon: const Icon(Icons.groups),
                  label: const Text("Who's coming"),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Asks an admin to confirm, then deletes the practice with its RSVPs and
/// attendance.
Future<void> confirmDeletePractice(
  BuildContext context,
  WidgetRef ref,
  Practice practice,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete practice?'),
      content: Text(
        '${practiceDateFormat.format(practice.startsAt)}'
        '${practice.venue.isEmpty ? '' : ' at ${practice.venue}'} will be '
        'removed for everyone, along with its RSVPs and attendance. '
        'This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirmDeletePractice'),
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await ref.read(repositoryProvider).deletePractice(practice.id);
    if (context.mounted) showSnack(context, 'Practice deleted');
  } catch (e) {
    if (context.mounted) showSnack(context, 'Could not delete practice: $e');
  }
}
