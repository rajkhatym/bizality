import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/supa.dart';
import '../../core/theme.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../common.dart';
import '../home/command_menu.dart';

class ChannelsPage extends ConsumerWidget {
  const ChannelsPage({super.key, this.selectedId});

  /// Channel iliyo wazi kwenye kidirisha cha kulia (skrini pana).
  final int? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider);
    final channels = ref.watch(channelsProvider);
    final last = ref.watch(lastMessagesProvider).value ?? const {};
    final profiles = ref.watch(profilesProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat'),
        actions: [
          IconButton(
            tooltip: 'Tafuta (${shortcutLabel('K')})',
            icon: const Icon(Icons.search),
            onPressed: () => openCommandMenu(context),
          ),
        ],
      ),
      floatingActionButton: me?.isAdmin == true
          ? NoteButton(icon: Icons.add, label: 'Channel mpya', onPressed: () => _createChannel(context))
          : null,
      body: channels.when(
        loading: () => const SkeletonList(rows: 4, leading: 48, square: true),
        error: (e, _) => ErrorView(e),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Hakuna channel bado'))
            : ListView.separated(
                // Kila channel ni kadi yenye kona za mviringo.
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = list[i];
                  final m = last[c.id];
                  final who = m == null
                      ? null
                      : (m.userId == me?.id ? 'Wewe' : profiles[m.userId]?.displayName.split(' ').first);
                  final preview = m == null
                      ? (c.description.isEmpty ? 'Hakuna ujumbe bado' : c.description)
                      : '$who: ${m.body.isEmpty ? '📷 Picha' : m.body}';
                  final scheme = Theme.of(context).colorScheme;
                  return Padding(
                    padding: EdgeInsets.zero,
                    child: Material(
                      color: c.id == selectedId ? scheme.surfaceContainerHighest : Tone.of(context).card,
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: c.id == selectedId ? scheme.outline : scheme.outlineVariant),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.go('/chat/${c.id}'),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    c.name.isEmpty ? '' : c.name.characters.first.toUpperCase(),
                                    style: TextStyle(
                                      fontFamily: serif,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            capFirst(c.name),
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: serif,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (m != null)
                                          Text(
                                            dayLabel(m.createdAt) == 'Leo'
                                                ? timeOnly(m.createdAt)
                                                : dayLabel(m.createdAt),
                                            style: Theme.of(context).textTheme.bodySmall?.merge(tabular),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      preview,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: scheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Jina (mfano: mauzo)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: desc,
              decoration: const InputDecoration(labelText: 'Maelezo'),
            ),
          ],
        ),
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
