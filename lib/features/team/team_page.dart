import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supa.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../../models/profile.dart';
import '../common.dart';

class TeamPage extends ConsumerWidget {
  const TeamPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider);
    final profiles = ref.watch(profilesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timu'),
        actions: [IconButton(tooltip: 'Toka', icon: const Icon(Icons.logout), onPressed: () => Repo.signOut())],
      ),
      body: profiles.when(
        loading: () => const SkeletonList(rows: 6),
        error: (e, _) => ErrorView(e),
        data: (map) {
          final people = map.values.toList()
            ..sort(
              (a, b) => a.role.index != b.role.index
                  ? a.role.index.compareTo(b.role.index)
                  : a.displayName.compareTo(b.displayName),
            );
          return ListView(
            children: [
              if (me != null)
                Card(
                  child: ListTile(
                    leading: Avatar(name: me.displayName, radius: 22),
                    title: Text(me.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Wewe · ${me.role.label}'),
                    trailing: IconButton(
                      tooltip: 'Hariri wasifu',
                      icon: const Icon(Icons.edit),
                      onPressed: () => _editMe(context, me),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  'Wafanyakazi (${people.length})',
                  style: Theme.of(context).textTheme.titleMedium?.merge(tabular),
                ),
              ),
              for (final p in people)
                ListTile(
                  leading: Avatar(name: p.displayName),
                  title: Text(p.displayName),
                  subtitle: Text(p.phone ?? '', style: tabular),
                  trailing: me?.isAdmin == true && p.id != me!.id
                      ? DropdownButton<Role>(
                          value: p.role,
                          underline: const SizedBox(),
                          items: [for (final r in Role.values) DropdownMenuItem(value: r, child: Text(r.label))],
                          onChanged: (r) async {
                            if (r == null) return;
                            try {
                              await Repo.setRole(p.id, r.value);
                            } catch (e) {
                              if (context.mounted) showSnack(context, friendlyError(e), error: true);
                            }
                          },
                        )
                      : RoleChip(p.role),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editMe(BuildContext context, Profile me) async {
    final name = TextEditingController(text: me.fullName);
    final phone = TextEditingController(text: me.phone ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Wasifu wangu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Jina'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: const InputDecoration(labelText: 'Simu'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ghairi')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hifadhi')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.updateMyProfile(name.text, phone.text);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }
}
