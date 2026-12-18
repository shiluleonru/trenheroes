import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import 'practice_card.dart';

/// Admin view: RSVPs for one practice, reminders, and attendance marking.
class WhosComingScreen extends ConsumerStatefulWidget {
  const WhosComingScreen({super.key, required this.practice});
  final Practice practice;

  @override
  ConsumerState<WhosComingScreen> createState() => _WhosComingScreenState();
}

class _WhosComingScreenState extends ConsumerState<WhosComingScreen> {
  late Set<String> _present = widget.practice.attended.toSet();
  bool _busy = false;

  bool get _started => DateTime.now().isAfter(widget.practice.startsAt);

  /// Push reminders need Cloud Functions (Blaze plan). On Spark the admin
  /// copies a ready-made message into the team's Teams/WhatsApp group.
  Future<void> _copyReminder(List<PlayerProfile> noReply) async {
    final when = practiceDateFormat.format(widget.practice.startsAt);
    final names = noReply.map((p) => p.name).join(', ');
    final text = 'Practice $when at ${widget.practice.venue}. '
        '${widget.practice.mapsUrl == null ? '' : 'Map: ${widget.practice.mapsUrl} '}'
        'Please RSVP in TrenHeroes.'
        '${names.isEmpty ? '' : ' Still waiting on: $names.'}';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showSnack(context, 'Reminder copied. Paste it in the team chat.');
  }

  Future<void> _saveAttendance() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(repositoryProvider)
          .saveAttendance(widget.practice.id, _present);
      if (mounted) showSnack(context, 'Attendance saved');
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save attendance: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rsvps = ref.watch(rsvpsProvider(widget.practice.id)).value ?? {};
    final players = ref.watch(activePlayersProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text("Who's coming")),
      body: ref.watch(activePlayersProvider).view((players) {
        final going = players.where((p) => rsvps[p.uid] == RsvpStatus.going);
        final cant = players.where((p) => rsvps[p.uid] == RsvpStatus.cant);
        final none = players.where((p) => !rsvps.containsKey(p.uid));

        Widget row(PlayerProfile p) => _started
            ? CheckboxListTile(
                value: _present.contains(p.uid),
                onChanged: (v) => setState(() {
                  _present = {..._present};
                  v == true ? _present.add(p.uid) : _present.remove(p.uid);
                }),
                secondary: PlayerAvatar(p),
                title: Text(p.name),
              )
            : ListTile(leading: PlayerAvatar(p), title: Text(p.name));

        Widget group(String title, Iterable<PlayerProfile> list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle('$title (${list.length})'),
                if (list.isNotEmpty)
                  Card(child: Column(children: [for (final p in list) row(p)])),
              ],
            );

        return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
                practiceDateFormat.format(widget.practice.startsAt),
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: BrandColors.navy)),
          ),
          if (_started)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Text('Tick everyone who turned up, then save.'),
            ),
          group('Going', going),
          group("Can't come", cant),
          group('No reply', none),
        ]);
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _started
              ? FilledButton.icon(
                  onPressed: _busy ? null : _saveAttendance,
                  icon: const Icon(Icons.fact_check),
                  label: const Text('Save attendance'))
              : FilledButton.icon(
                  onPressed: () => _copyReminder(players
                      .where((p) => !rsvps.containsKey(p.uid))
                      .toList()),
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy reminder for no-replies')),
        ),
      ),
    );
  }
}
