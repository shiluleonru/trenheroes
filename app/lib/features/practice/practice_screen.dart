import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../admin/grounds_screen.dart';
import 'practice_card.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Practice calendar')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const NewPracticeSheet()),
              icon: const Icon(Icons.add),
              label: const Text('Schedule'))
          : null,
      body: ref.watch(upcomingPracticesProvider).view((list) => list.isEmpty
          ? const Center(child: Text('No upcoming practice.'))
          : ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [for (final p in list) PracticeCard(practice: p)],
            )),
    );
  }
}

class NewPracticeSheet extends ConsumerStatefulWidget {
  const NewPracticeSheet({super.key});
  @override
  ConsumerState<NewPracticeSheet> createState() => _NewPracticeSheetState();
}

class _NewPracticeSheetState extends ConsumerState<NewPracticeSheet> {
  final _title = TextEditingController(text: 'Nets and fielding drills');
  Ground? _ground;
  DateTime _when = _nextSaturdayMorning();
  bool _saving = false;

  static DateTime _nextSaturdayMorning() {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day, 6, 30);
    while (d.weekday != DateTime.saturday || !d.isAfter(now)) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  Future<void> _pick() async {
    final date = await showDatePicker(
        context: context,
        initialDate: _when,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 365)));
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time == null) return;
    setState(() => _when =
        DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(repositoryProvider).createPractice(
          title: _title.text.trim(),
          venue: _ground?.name ?? '',
          mapsUrl: _ground?.mapsUrl,
          startsAt: _when,
          createdBy: ref.read(authUserProvider).value!.uid);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Could not schedule: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _addNew = '__add__';

  Widget _groundPicker() {
    final grounds = ref.watch(groundsProvider).value ?? const <Ground>[];
    _ground ??= grounds.isEmpty ? null : grounds.first;
    return DropdownButtonFormField<String>(
      key: ValueKey(grounds.length),
      initialValue: _ground?.id,
      decoration: const InputDecoration(labelText: 'Where'),
      items: [
        for (final g in grounds) DropdownMenuItem(value: g.id, child: Text(g.name)),
        const DropdownMenuItem(
            value: _addNew,
            child: Row(children: [
              Icon(Icons.add_location_alt, size: 18),
              SizedBox(width: 8),
              Text('Add a ground…'),
            ])),
      ],
      onChanged: (id) async {
        if (id == _addNew) {
          final g = await showAddGroundDialog(context, ref);
          if (g != null) setState(() => _ground = g);
          return;
        }
        setState(() => _ground = grounds.firstWhere((g) => g.id == id));
      },
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Schedule practice',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'What')),
          _groundPicker(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: Text(practiceDateFormat.format(_when)),
            trailing: const Icon(Icons.edit),
            onTap: _pick,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Schedule')),
          ),
        ]),
      );
}
