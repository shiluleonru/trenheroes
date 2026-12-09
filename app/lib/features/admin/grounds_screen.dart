import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/maps.dart';
import '../../data/models.dart';

/// Admins keep a list of grounds with their Google Maps links.
class GroundsScreen extends ConsumerWidget {
  const GroundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Grounds')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showAddGroundDialog(context, ref),
          icon: const Icon(Icons.add_location_alt),
          label: const Text('Add ground'),
        ),
        body: ref.watch(groundsProvider).view((grounds) => grounds.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'No grounds yet. Add one with its Google Maps link so '
                      'players get directions.',
                      textAlign: TextAlign.center),
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 96),
                children: [
                  for (final g in grounds)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.place,
                            color: BrandColors.primary),
                        title: Text(g.name),
                        subtitle: Text(g.mapsUrl,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => openMaps(g.mapsUrl),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () =>
                              ref.read(repositoryProvider).deleteGround(g.id),
                        ),
                      ),
                    ),
                ],
              )),
      );
}

Future<void> openMaps(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Asks for a ground name and Google Maps link; saves and returns it.
Future<Ground?> showAddGroundDialog(BuildContext context, WidgetRef ref) =>
    showDialog<Ground>(context: context, builder: (_) => const _AddGround());

class _AddGround extends ConsumerStatefulWidget {
  const _AddGround();
  @override
  ConsumerState<_AddGround> createState() => _AddGroundState();
}

class _AddGroundState extends ConsumerState<_AddGround> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _link = TextEditingController();
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final g = await ref.read(repositoryProvider).addGround(
          _name.text.trim(), normalizeMapsUrl(_link.text)!);
      if (mounted) Navigator.of(context).pop(g);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save ground: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add ground'),
        content: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Name', hintText: 'Office ground'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Name the ground' : null,
            ),
            TextFormField(
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'Google Maps link',
                  hintText: 'https://maps.app.goo.gl/...',
                  helperText: 'In Google Maps: Share → Copy link',
                  helperMaxLines: 2),
              validator: (v) => normalizeMapsUrl(v ?? '') == null
                  ? 'Paste a Google Maps link'
                  : null,
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: _saving ? null : _save, child: const Text('Save')),
        ],
      );
}
