import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supa.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../common.dart';

class ChannelsPage extends ConsumerWidget {
  const ChannelsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider);
    final channels = ref.watch(channelsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Channels')),
      floatingActionButton: me?.isAdmin == true
          ? FloatingActionButton.extended(
              onPressed: () => _createChannel(context),
              icon: const Icon(Icons.add),
              label: const Text('Channel mpya'),
            )
          : null,
      body: channels.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(e),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Hakuna channel bado'))
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final c = list[i];
                  return ListTile(
                    leading: const CircleAvatar(child: Text('#')),
                    title: Text('# ${c.name}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: c.description.isEmpty ? null : Text(c.description),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/chat/${c.id}'),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _createChannel(BuildContext context) async {
    final name = TextEditingController();
    final desc = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Channel mpya'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Jina (mfano: mauzo)', prefixText: '# '),
          ),
          const SizedBox(height: 12),
          TextField(controller: desc, decoration: const InputDecoration(labelText: 'Maelezo')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ghairi')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Unda')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.createChannel(name.text.replaceAll(' ', '-'), desc.text);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }
}
