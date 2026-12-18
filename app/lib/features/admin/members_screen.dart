import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/domain.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// Admins approve sign-up requests and manage who may use TrenHeroes.
class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(pendingRequestsProvider).value ?? const [];
    final blocked = ref.watch(blockedProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Player access'),
        actions: [
          IconButton(
            key: const Key('blockEmail'),
            tooltip: 'Block an email',
            icon: const Icon(Icons.block),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const BlockEmailDialog(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const AddMemberDialog(),
        ),
        icon: const Icon(Icons.person_add),
        label: const Text('Add by email'),
      ),
      body: ref
          .watch(membersProvider)
          .view(
            (members) => ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                SectionTitle('Waiting for approval (${requests.length})'),
                if (requests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(
                      'No new requests. When someone signs in with '
                      'a Google account for the first time, they show up '
                      'here.',
                    ),
                  ),
                for (final r in requests) RequestCard(request: r),
                SectionTitle('Approved (${members.length})'),
                for (final m in members)
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.verified_user,
                        color: BrandColors.primary,
                      ),
                      title: Text(m.name ?? m.email),
                      subtitle: m.name == null ? null : Text(m.email),
                      trailing: IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmRemove(context, ref, m.email),
                      ),
                    ),
                  ),
                SectionTitle('Blocked (${blocked.length})'),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    'Blocked emails can\'t use TrenHeroes at all, even '
                    '@trenser.com accounts. Block someone who has left '
                    'Trenser.',
                  ),
                ),
                for (final email in blocked)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.block, color: Colors.black54),
                      title: Text(email),
                      trailing: TextButton(
                        onPressed: () =>
                            ref.read(repositoryProvider).unblockEmail(email),
                        child: const Text('Unblock'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    String email,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove access?'),
        content: Text('$email will no longer be able to use TrenHeroes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(repositoryProvider).removeMember(email);
  }
}

/// Blocks an email: it loses access straight away and is taken off the
/// approved list.
class BlockEmailDialog extends ConsumerStatefulWidget {
  const BlockEmailDialog({super.key});
  @override
  ConsumerState<BlockEmailDialog> createState() => _BlockEmailDialogState();
}

class _BlockEmailDialogState extends ConsumerState<BlockEmailDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final me = ref.read(authUserProvider).value?.email;
    if (me == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(repositoryProvider)
          .blockEmail(normalizeEmail(_email.text)!, me);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not block: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authUserProvider).value?.email?.toLowerCase();
    return AlertDialog(
      title: const Text('Block an email'),
      content: Form(
        key: _form,
        child: TextFormField(
          key: const Key('blockedEmail'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email to block',
            hintText: 'name@trenser.com',
          ),
          validator: (v) {
            final email = normalizeEmail(v);
            if (email == null) return 'Enter an email address';
            if (email == me) return 'You can\'t block yourself';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Block'),
        ),
      ],
    );
  }
}

class AddMemberDialog extends ConsumerStatefulWidget {
  const AddMemberDialog({super.key});
  @override
  ConsumerState<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends ConsumerState<AddMemberDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final me = ref.read(authUserProvider).value?.email;
    if (me == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(repositoryProvider)
          .addMember(normalizeEmail(_email.text)!, _name.text.trim(), me);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not approve: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a Trensian by email'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            key: const Key('memberEmail'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Google account email',
              hintText: 'name@gmail.com',
            ),
            validator: (v) =>
                normalizeEmail(v) == null ? 'Enter an email address' : null,
          ),
          TextFormField(
            controller: _name,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Name (optional)',
              hintText: 'Arjun Nair',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Approve'),
      ),
    ],
  );
}

/// One sign-up request with Approve and Reject buttons.
class RequestCard extends ConsumerStatefulWidget {
  const RequestCard({super.key, required this.request});
  final AccessRequest request;
  @override
  ConsumerState<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<RequestCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failed) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showSnack(context, '$failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final repo = ref.read(repositoryProvider);
    final me = ref.read(authUserProvider).value?.email ?? '';
    final url = r.photoUrl;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: BrandColors.sky,
                  foregroundImage: url == null ? null : NetworkImage(url),
                  child: const Icon(Icons.person, color: BrandColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        r.email,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repo.rejectRequest(r.email),
                          'Could not reject',
                        ),
                  child: const Text('Reject'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: Key('approve-${r.email}'),
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repo.approveRequest(r, me),
                          'Could not approve',
                        ),
                  child: const Text('Approve'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
