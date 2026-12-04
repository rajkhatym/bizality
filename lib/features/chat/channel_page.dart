import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../core/supa.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../../models/chat.dart';
import '../../models/profile.dart';
import '../common.dart';
import 'attachment_image.dart';

class ChannelPage extends ConsumerStatefulWidget {
  const ChannelPage({super.key, required this.channelId});
  final int channelId;

  @override
  ConsumerState<ChannelPage> createState() => _ChannelPageState();
}

class _ChannelPageState extends ConsumerState<ChannelPage> {
  final _text = TextEditingController();
  XFile? _image;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty && _image == null) return;
    setState(() => _sending = true);
    try {
      await Repo.sendMessage(widget.channelId, body, image: _image);
      _text.clear();
      setState(() => _image = null);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final channel = ref.watch(channelsProvider).value?.where((c) => c.id == widget.channelId).firstOrNull;
    final messages = ref.watch(messagesProvider(widget.channelId));
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    final me = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('# ${channel?.name ?? ''}'),
          if ((channel?.description ?? '').isNotEmpty)
            Text(channel!.description, style: const TextStyle(fontSize: 12)),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: messages.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(e),
            data: (list) => list.isEmpty
                ? const Center(child: Text('Anzisha mazungumzo 👋\nTaja order kwa #namba, mfano #12'))
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final idx = list.length - 1 - i;
                      final m = list[idx];
                      final prev = idx > 0 ? list[idx - 1] : null;
                      final newDay = prev == null || dayLabel(prev.createdAt) != dayLabel(m.createdAt);
                      final grouped = !newDay &&
                          prev.userId == m.userId &&
                          m.createdAt.difference(prev.createdAt).inMinutes < 5;
                      return Column(children: [
                        if (newDay) _DayDivider(dayLabel(m.createdAt)),
                        _MessageTile(
                          message: m,
                          author: profiles[m.userId],
                          showHeader: !grouped,
                          canDelete: m.userId == me?.id || me?.isAdmin == true,
                        ),
                      ]);
                    },
                  ),
          ),
        ),
        const Divider(height: 1),
        if (_image != null)
          ListTile(
            dense: true,
            leading: const Icon(Icons.image),
            title: Text(_image!.name, overflow: TextOverflow.ellipsis),
            trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _image = null)),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
            child: Row(children: [
              IconButton(
                tooltip: 'Ambatisha picha',
                icon: const Icon(Icons.add_photo_alternate_outlined),
                onPressed: _sending
                    ? null
                    : () async {
                        final img = await pickImage(context);
                        if (img != null) setState(() => _image = img);
                      },
              ),
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Andika kwenye #${channel?.name ?? ''}',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                tooltip: 'Tuma',
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _DayDivider extends StatelessWidget {
  const _DayDivider(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
          const Expanded(child: Divider()),
        ]),
      );
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({
    required this.message,
    required this.author,
    required this.showHeader,
    required this.canDelete,
  });

  final Message message;
  final Profile? author;
  final bool showHeader;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final name = author?.displayName ?? 'Mtumiaji';
    final theme = Theme.of(context);
    return InkWell(
      onLongPress: canDelete ? () => _confirmDelete(context) : null,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, showHeader ? 8 : 1, 12, 1),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 40, child: showHeader ? Avatar(name: name) : null),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (showHeader)
                Row(children: [
                  Flexible(
                    child: Text(name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 6),
                  if (author != null && author!.role != Role.staff) RoleChip(author!.role),
                  const SizedBox(width: 6),
                  Text(timeOnly(message.createdAt), style: theme.textTheme.bodySmall),
                ]),
              if (message.body.isNotEmpty) SelectableText(message.body),
              if (message.orderId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ActionChip(
                    avatar: const Icon(Icons.local_shipping, size: 16),
                    label: Text('Fungua Order #${message.orderId}'),
                    onPressed: () => context.go('/orders/${message.orderId}'),
                  ),
                ),
              if (message.attachmentPath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AttachmentImage(bucket: 'attachments', path: message.attachmentPath!),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Futa ujumbe?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hapana')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Futa')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.deleteMessage(message.id);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }
}
