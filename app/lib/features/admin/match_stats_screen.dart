import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// Captain/admin enters one player's figures from a match scorecard
/// (typically copied from CricHeroes by hand; we never scrape it).
class MatchStatsScreen extends ConsumerStatefulWidget {
  const MatchStatsScreen({super.key});
  @override
  ConsumerState<MatchStatsScreen> createState() => _MatchStatsScreenState();
}

class _MatchStatsScreenState extends ConsumerState<MatchStatsScreen> {
  final _form = GlobalKey<FormState>();
  final _match = TextEditingController();
  final _fields = {
    for (final k in [
      'runs',
      'balls',
      'wickets',
      'runsConceded',
      'catches',
      'runOuts',
      'stumpings'
    ])
      k: TextEditingController()
  };
  final _overs = TextEditingController();
  String? _uid;
  bool _notOut = false;
  DateTime _playedOn = DateTime.now();
  bool _saving = false;

  int _n(String k) => int.tryParse(_fields[k]!.text) ?? 0;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final cheers = await ref.read(repositoryProvider).addMatchStat(
          MatchStatEntry(
            uid: _uid!,
            matchName: _match.text.trim(),
            playedOn: _playedOn,
            runs: _n('runs'),
            balls: _n('balls'),
            notOut: _notOut,
            wickets: _n('wickets'),
            runsConceded: _n('runsConceded'),
            overs: double.tryParse(_overs.text) ?? 0,
            catches: _n('catches'),
            runOuts: _n('runOuts'),
            stumpings: _n('stumpings'),
          ),
          ref.read(authUserProvider).value!.uid);
      if (!mounted) return;
      showSnack(
          context,
          cheers.isEmpty
              ? 'Saved. Leaderboards updated.'
              : 'Saved. Cheer posted: ${cheers.map((c) => c.title).join(', ')}');
      setState(() {
        _uid = null;
        _notOut = false;
        for (final c in _fields.values) {
          c.clear();
        }
        _overs.clear();
      });
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _num(String key, String label) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextFormField(
            controller: _fields[key],
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: label),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Enter match figures')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _match,
            decoration: const InputDecoration(
                labelText: 'Match', hintText: 'Trenser League vs ...'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Name the match' : null,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(DateFormat('EEE, d MMM y').format(_playedOn)),
            onTap: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: _playedOn,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now());
              if (d != null) setState(() => _playedOn = d);
            },
          ),
          DropdownButtonFormField<String>(
            initialValue: _uid,
            decoration: const InputDecoration(labelText: 'Player'),
            items: [
              for (final p in players)
                DropdownMenuItem(value: p.uid, child: Text(p.name))
            ],
            onChanged: (v) => setState(() => _uid = v),
            validator: (v) => v == null ? 'Pick a player' : null,
          ),
          const SizedBox(height: 12),
          const Text('Batting'),
          Row(children: [_num('runs', 'Runs'), _num('balls', 'Balls')]),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _notOut,
            onChanged: (v) => setState(() => _notOut = v ?? false),
            title: const Text('Not out'),
          ),
          const Text('Bowling'),
          Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: TextFormField(
                  controller: _overs,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Overs'),
                ),
              ),
            ),
            _num('wickets', 'Wickets'),
            _num('runsConceded', 'Runs'),
          ]),
          const SizedBox(height: 12),
          const Text('Fielding'),
          Row(children: [
            _num('catches', 'Catches'),
            _num('runOuts', 'Run outs'),
            _num('stumpings', 'Stumpings'),
          ]),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: _saving ? null : _save, child: const Text('Save')),
        ]),
      ),
    );
  }
}
