import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../practice/practice_card.dart';

/// Admin screen for a practice that took place but was never scheduled in
/// the app: pick the date and ground, tick who came, save. It is stored as
/// a normal practice with attendance already taken, so it shows up in the
/// attendance sheet and counts towards everyone's %.
class RecordPracticeScreen extends ConsumerStatefulWidget {
  const RecordPracticeScreen({super.key});

  @override
  ConsumerState<RecordPracticeScreen> createState() =>
      _RecordPracticeScreenState();
}

class _RecordPracticeScreenState extends ConsumerState<RecordPracticeScreen> {
  final _title = TextEditingController(text: 'Nets and fielding drills');
  Ground? _ground;
  DateTime _when = lastSaturdayMorning(DateTime.now());
  Set<String> _present = {};
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (time == null) return;
    var picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    // Past practices only; a future one belongs in the calendar.
    if (picked.isAfter(now)) picked = now;
    setState(() => _when = picked);
  }

  Future<void> _save() async {
    if (_present.isEmpty) {
      showSnack(context, 'Tick at least one player who attended.');
      return;
    }
    setState(() => _saving = true);
    try {
      final title = _title.text.trim();
      await ref
          .read(repositoryProvider)
          .recordPastPractice(
            title: title.isEmpty ? 'Practice' : title,
            venue: _ground?.name ?? '',
            mapsUrl: _ground?.mapsUrl,
            startsAt: _when,
            createdBy: ref.read(authUserProvider).value?.uid ?? '',
            attended: _present,
          );
      if (!mounted) return;
      showSnack(context, 'Practice added with ${_present.length} attended');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save practice: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grounds = ref.watch(groundsProvider).value ?? const <Ground>[];
    ref.watch(authUserProvider); // keep the signed-in user ready for save
    return Scaffold(
      appBar: AppBar(title: const Text('Add missed practice')),
      body: ref.watch(activePlayersProvider).view((players) {
        final sorted = [...players]..sort((a, b) => a.name.compareTo(b.name));
        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'For a practice that happened but wasn\'t scheduled in the '
                'app. It goes straight into the attendance sheet.',
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(labelText: 'What'),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _ground?.id,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Where'),
                      hint: const Text('Pick a ground (optional)'),
                      items: [
                        for (final g in grounds)
                          DropdownMenuItem(value: g.id, child: Text(g.name)),
                      ],
                      onChanged: (id) => setState(
                        () => _ground = grounds.firstWhere((g) => g.id == id),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event),
                      title: Text(practiceDateFormat.format(_when)),
                      trailing: const Icon(Icons.edit),
                      onTap: _pick,
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle('Who attended (${_present.length})'),
            Card(
              child: Column(
                children: [
                  for (final p in sorted)
                    CheckboxListTile(
                      value: _present.contains(p.uid),
                      onChanged: (v) => setState(() {
                        _present = {..._present};
                        v == true
                            ? _present.add(p.uid)
                            : _present.remove(p.uid);
                      }),
                      secondary: PlayerAvatar(p),
                      title: Text(p.name),
                      activeColor: BrandColors.primary,
                    ),
                ],
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.fact_check),
            label: const Text('Save practice and attendance'),
          ),
        ),
      ),
    );
  }
}

/// The most recent Saturday 6:30 AM before [now], the usual practice slot.
DateTime lastSaturdayMorning(DateTime now) {
  var d = DateTime(now.year, now.month, now.day, 6, 30);
  while (d.weekday != DateTime.saturday || d.isAfter(now)) {
    d = d.subtract(const Duration(days: 1));
  }
  return d;
}
