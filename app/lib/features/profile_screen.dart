import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/cricheroes.dart';
import '../data/models.dart';

const playingRoles = ['Batter', 'Bowler', 'All-rounder', 'Wicket-keeper'];
const battingStyles = ['Right-hand bat', 'Left-hand bat'];
const bowlingStyles = [
  'Right-arm fast',
  'Right-arm medium',
  'Left-arm fast',
  'Left-arm medium',
  'Off spin',
  'Leg spin',
  'Left-arm spin',
  'Does not bowl',
];

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final past = ref.watch(pastPracticesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: () => ref.read(authServiceProvider).signOut(),
        ),
      ]),
      body: ref.watch(myProfileProvider).view((me) {
        if (me == null) return const LoadingView();
        final pct = attendancePercent(me.uid, past);
        final s = me.stats;
        return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const SizedBox(height: 16),
          Center(child: PlayerAvatar(me, radius: 44)),
          const SizedBox(height: 10),
          Center(
            child: Text(me.name,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: BrandColors.navy)),
          ),
          Center(
            child: Text(
                [me.department, if (me.jersey != null) 'Jersey ${me.jersey}']
                    .whereType<String>()
                    .join(' · '),
                style: const TextStyle(color: Colors.black54)),
          ),
          if (me.roleLine.isNotEmpty)
            Center(child: Text(me.roleLine)),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => EditProfileScreen(profile: me))),
              icon: const Icon(Icons.edit),
              label: const Text('Edit profile'),
            ),
          ),
          const SectionTitle('Career'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(children: [
              Row(children: [
                StatTile(label: 'Matches', value: '${s.matches}'),
                StatTile(label: 'Runs', value: '${s.runs}'),
                StatTile(label: 'High score', value: '${s.highScore}'),
              ]),
              Row(children: [
                StatTile(label: 'Wickets', value: '${s.wickets}'),
                StatTile(label: 'Catches', value: '${s.catches}'),
                StatTile(
                    label: 'Attendance',
                    value: pct == null ? '–' : '${pct.round()}%'),
              ]),
            ]),
          ),
          const SectionTitle('CricHeroes profile'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.link, color: BrandColors.primary),
              title: Text(me.cricHeroesUrl == null ? 'Not linked' : 'Linked'),
              subtitle: Text(me.cricHeroesUrl ??
                  'Add your CricHeroes profile link in Edit profile. '
                      'Automatic match import comes once CricHeroes grants access.'),
              onTap: me.cricHeroesUrl == null
                  ? null
                  : () => launchUrl(Uri.parse(me.cricHeroesUrl!),
                      mode: LaunchMode.externalApplication),
            ),
          ),
        ]);
      }),
    );
  }
}

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, required this.profile});
  final PlayerProfile profile;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _department = TextEditingController(text: widget.profile.department);
  late final _jersey = TextEditingController(text: widget.profile.jersey);
  late final _cricHeroes =
      TextEditingController(text: widget.profile.cricHeroesUrl);
  late final _scorecardName =
      TextEditingController(text: widget.profile.scorecardName);
  late String? _role = widget.profile.playingRole;
  late String? _bat = widget.profile.battingStyle;
  late String? _bowl = widget.profile.bowlingStyle;
  bool _saving = false;

  String? _clean(String text) => text.trim().isEmpty ? null : text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(repositoryProvider).updateProfile(widget.profile.uid, {
        'department': _clean(_department.text),
        'jersey': _clean(_jersey.text),
        'playingRole': _role,
        'battingStyle': _bat,
        'bowlingStyle': _bowl,
        'cricHeroesUrl': normalizeCricHeroesUrl(_cricHeroes.text),
        'scorecardName': _clean(_scorecardName.text),
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dropdown(String label, List<String> options, String? value,
          ValueChanged<String?> onChanged) =>
      DropdownButtonFormField<String>(
        initialValue: options.contains(value) ? value : null,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final o in options) DropdownMenuItem(value: o, child: Text(o))
        ],
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            TextFormField(
                controller: _department,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Department')),
            TextFormField(
                controller: _jersey,
                maxLength: 4,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jersey number')),
            _dropdown('Playing role', playingRoles, _role,
                (v) => setState(() => _role = v)),
            _dropdown('Batting', battingStyles, _bat,
                (v) => setState(() => _bat = v)),
            _dropdown('Bowling', bowlingStyles, _bowl,
                (v) => setState(() => _bowl = v)),
            TextFormField(
              controller: _cricHeroes,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'CricHeroes profile link',
                  hintText: 'https://cricheroes.com/player-profile/...'),
              validator: (v) => v == null ||
                      v.trim().isEmpty ||
                      normalizeCricHeroesUrl(v) != null
                  ? null
                  : 'Paste a link to your profile on cricheroes.com',
            ),
            TextFormField(
              controller: _scorecardName,
              maxLength: 60,
              decoration: const InputDecoration(
                  labelText: 'Name on scorecards (optional)',
                  helperText:
                      'If CricHeroes shows you differently, e.g. "Arjun N"'),
            ),
            const SizedBox(height: 24),
            FilledButton(
                onPressed: _saving ? null : _save, child: const Text('Save')),
          ]),
        ),
      );
}
