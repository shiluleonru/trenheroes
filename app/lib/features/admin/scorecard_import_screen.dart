import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/name_match.dart';
import '../../data/pdf_text.dart';
import '../../data/scorecard_parser.dart';

/// Upload a scorecard (PDF or text), check who's who, save everyone at once.
class ScorecardImportScreen extends ConsumerStatefulWidget {
  const ScorecardImportScreen({super.key});
  @override
  ConsumerState<ScorecardImportScreen> createState() =>
      _ScorecardImportScreenState();
}

class _Row {
  _Row(this.figures, this.uid);
  final ScorecardFigures figures;
  String? uid; // null = skip (not a Trensian)
}

class _ScorecardImportScreenState extends ConsumerState<ScorecardImportScreen> {
  final _paste = TextEditingController();
  final _match = TextEditingController();
  DateTime _playedOn = DateTime.now();
  List<_Row>? _rows;
  bool _busy = false;
  String? _status;

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
        type: FileType.custom, allowedExtensions: ['pdf', 'txt', 'csv']);
    if (files.isEmpty) return;
    setState(() {
      _busy = true;
      _status = 'Reading ${files.first.name}…';
    });
    try {
      final file = files.first;
      final bytes = await file.readAsBytes();
      final text = file.name.toLowerCase().endsWith('.pdf')
          ? await pdfToText(bytes)
          : utf8.decode(bytes, allowMalformed: true);
      _read(text, source: file.name);
    } catch (e) {
      setState(() => _status = 'Could not read that file: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _read(String text, {String? source}) {
    final parsed = parseScorecard(text);
    final players = ref.read(playersProvider).value ?? const [];
    final rows = [
      for (final f in parsed.players)
        _Row(f, bestProfileMatch(f.name, players)?.uid)
    ];
    final matched = rows.where((r) => r.uid != null).length;
    if (_match.text.trim().isEmpty && source != null) {
      _match.text = source.replaceAll(RegExp(r'\.(pdf|txt|csv)$'), '');
    }
    setState(() {
      _rows = rows;
      _status = rows.isEmpty
          ? 'No batting or bowling figures found. Try copying the scorecard text and pasting it below.'
          : 'Found ${rows.length} players, matched $matched to TrenHeroes profiles. Check them below.';
    });
  }

  Future<void> _save() async {
    final rows = _rows!.where((r) => r.uid != null).toList();
    if (_match.text.trim().isEmpty) {
      showSnack(context, 'Name the match first');
      return;
    }
    final uids = rows.map((r) => r.uid).toList();
    if (uids.toSet().length != uids.length) {
      showSnack(context, 'Two scorecard names point to the same player. Fix that first.');
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(repositoryProvider);
    final me = ref.read(authUserProvider).value!.uid;
    final players = {
      for (final p in ref.read(playersProvider).value ?? const <PlayerProfile>[])
        p.uid: p
    };
    final cheers = <String>[];
    try {
      for (final r in rows) {
        final f = r.figures;
        final made = await repo.addMatchStat(
            MatchStatEntry(
              uid: r.uid!,
              matchName: _match.text.trim(),
              playedOn: _playedOn,
              runs: f.runs,
              balls: f.balls,
              notOut: f.notOut,
              wickets: f.wickets,
              runsConceded: f.runsConceded,
              overs: f.overs,
              catches: f.catches,
              runOuts: f.runOuts,
              stumpings: f.stumpings,
            ),
            me);
        cheers.addAll(made.map((m) => m.title));
        // Remember unusual scorecard names so the next upload matches itself.
        final p = players[r.uid];
        if (p != null && nameMatchScore(f.name, p) < 0.85) {
          await repo.setScorecardName(r.uid!, f.name);
        }
      }
      if (!mounted) return;
      showSnack(
          context,
          'Saved ${rows.length} players.'
          '${cheers.isEmpty ? '' : ' Cheers: ${cheers.join(', ')}'}');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Stopped while saving: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider).value ?? const [];
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload scorecard')),
      body: ListView(padding: const EdgeInsets.only(bottom: 100), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text(
                  'Upload the scorecard PDF, or copy the scorecard text and paste it. '
                  'Players are matched to TrenHeroes profiles; you check them before saving.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _pickFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Upload PDF or text file'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _paste,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(
                    labelText: '…or paste scorecard text',
                    border: OutlineInputBorder()),
              ),
              Row(children: [
                TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null) _paste.text = data!.text!;
                  },
                  icon: const Icon(Icons.content_paste),
                  label: const Text('Paste'),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: _busy ? null : () => _read(_paste.text),
                  child: const Text('Read text'),
                ),
              ]),
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_status!,
                      key: const Key('importStatus'),
                      style: const TextStyle(color: BrandColors.navy)),
                ),
            ]),
          ),
        ),
        if (rows != null && rows.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Column(children: [
                TextField(
                    controller: _match,
                    decoration: const InputDecoration(labelText: 'Match')),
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
              ]),
            ),
          ),
          SectionTitle('Trensians (${rows.where((r) => r.uid != null).length})'),
          for (final r in rows.where((r) => r.uid != null))
            _PlayerRow(row: r, players: players, onChanged: () => setState(() {})),
          SectionTitle('Not matched (${rows.where((r) => r.uid == null).length})'),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text('Opponents stay here. If one of these is a Trensian, pick their profile.',
                style: TextStyle(color: Colors.black54)),
          ),
          for (final r in rows.where((r) => r.uid == null))
            _PlayerRow(row: r, players: players, onChanged: () => setState(() {})),
        ],
      ]),
      bottomNavigationBar: rows == null || rows.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _busy || !rows.any((r) => r.uid != null) ? null : _save,
                  icon: const Icon(Icons.save),
                  label: Text(
                      'Save figures for ${rows.where((r) => r.uid != null).length} players'),
                ),
              ),
            ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow(
      {required this.row, required this.players, required this.onChanged});
  final _Row row;
  final List<PlayerProfile> players;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final f = row.figures;
    Widget num(String label, String value, void Function(String) set,
            {bool decimal = false}) =>
        SizedBox(
          width: 64,
          child: TextFormField(
            initialValue: value,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            decoration: InputDecoration(labelText: label, isDense: true),
            onChanged: set,
          ),
        );
    int n(String v) => int.tryParse(v) ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(f.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: BrandColors.navy)),
            ),
            const Icon(Icons.arrow_forward, size: 16, color: Colors.black38),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: DropdownButton<String?>(
                isExpanded: true,
                value: row.uid,
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('Skip (not a Trensian)')),
                  for (final p in players)
                    DropdownMenuItem(value: p.uid, child: Text(p.name)),
                ],
                onChanged: (v) {
                  row.uid = v;
                  onChanged();
                },
              ),
            ),
          ]),
          if (row.uid != null)
            Wrap(spacing: 8, runSpacing: 4, children: [
              num('Runs', '${f.runs}', (v) => f.runs = n(v)),
              num('Balls', '${f.balls}', (v) => f.balls = n(v)),
              num('Overs', f.overs == 0 ? '0' : '${f.overs}',
                  (v) => f.overs = double.tryParse(v) ?? 0,
                  decimal: true),
              num('Wkts', '${f.wickets}', (v) => f.wickets = n(v)),
              num('Runs con.', '${f.runsConceded}', (v) => f.runsConceded = n(v)),
              num('Catches', '${f.catches}', (v) => f.catches = n(v)),
              num('Run outs', '${f.runOuts}', (v) => f.runOuts = n(v)),
              num('Stumped', '${f.stumpings}', (v) => f.stumpings = n(v)),
              FilterChip(
                label: const Text('Not out'),
                selected: f.notOut,
                onSelected: (v) {
                  f.notOut = v;
                  onChanged();
                },
              ),
            ])
          else
            Text(f.toString().substring(f.name.length + 2),
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ]),
      ),
    );
  }
}
