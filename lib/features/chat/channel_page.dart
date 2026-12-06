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
      backgroundColor: chatBackground(context),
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
                          mine: m.userId == me?.id,
                        ),
                      ]);
                    },
                  ),
          ),
        ),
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
                    hintText: 'Andika ujumbe',
                    isDense: true,
                    filled: true,
                    fillColor: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF2A2433)
                        : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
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
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF2A2433) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
          ),
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
      ),
    );
  }
}

/// Rangi ya nyuma ya chat (kama WhatsApp, kwa rangi za app).
Color chatBackground(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF14101A) : const Color(0xFFEFE7EF);

/// Kiputo cha ujumbe: vyako kulia (rangi ya app), vya wengine kushoto (cheupe, na jina).
class _MessageTile extends StatelessWidget {
  const _MessageTile({
    required this.message,
    required this.author,
    required this.showHeader,
    required this.canDelete,
    required this.mine,
  });

  final Message message;
  final Profile? author;
  final bool showHeader;
  final bool canDelete;
  final bool mine;

  // Rangi angavu zaidi kwa dark mode ili majina yasomeke.
  static const _nameColorsDark = [
    Color(0xFF4DD0C8), Color(0xFF8C9EFF), Color(0xFFFFAB66), Color(0xFFF48FB1),
    Color(0xFF81C784), Color(0xFF64B5F6), Color(0xFFCE93D8), Color(0xFFBCAAA4),
  ];

  static const _nameColors = [
    Color(0xFF0B7A75), Color(0xFF3949AB), Color(0xFFD35400), Color(0xFFAD1457),
    Color(0xFF2E7D32), Color(0xFF1565C0), Color(0xFF6A1B9A), Color(0xFF795548),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final name = author?.displayName ?? 'Mtumiaji';
    final palette = dark ? _nameColorsDark : _nameColors;
    final nameColor = palette[name.codeUnits.fold<int>(0, (a, b) => a + b) % palette.length];
    final bubbleColor = mine
        ? (dark ? const Color(0xFF4A2E57) : const Color(0xFFE3CDEB))
        : (dark ? const Color(0xFF2A2433) : Colors.white);
    final maxWidth = (MediaQuery.sizeOf(context).width * 0.78).clamp(0.0, 520.0);
    const r = Radius.circular(12);
    final radius = BorderRadius.only(
      topLeft: !mine && showHeader ? const Radius.circular(2) : r,
      topRight: mine && showHeader ? const Radius.circular(2) : r,
      bottomLeft: r,
      bottomRight: r,
    );
    final time = Row(mainAxisSize: MainAxisSize.min, children: [
      Text(timeOnly(message.createdAt),
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
      if (mine) ...[
        const SizedBox(width: 3),
        Icon(Icons.done, size: 14, color: theme.colorScheme.onSurfaceVariant),
      ],
    ]);

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: EdgeInsets.only(top: showHeader ? 6 : 2),
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 5),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 1.5, offset: Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (!mine && showHeader)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: nameColor, fontWeight: FontWeight.w700, fontSize: 13.5)),
              ),
              if (author != null && author!.role != Role.staff) ...[
                const SizedBox(width: 6),
                Text(author!.role.label,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
              ],
            ]),
          ),
        if (message.attachmentPath != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: AttachmentImage(bucket: 'attachments', path: message.attachmentPath!),
          ),
        if (message.body.isNotEmpty)
          // Saa inakaa mwishoni mwa maandishi kama WhatsApp.
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            children: [
              SelectableText(message.body, style: const TextStyle(fontSize: 15.5, height: 1.3)),
              Padding(padding: const EdgeInsets.only(top: 4), child: time),
            ],
          )
        else
          Align(alignment: Alignment.centerRight, widthFactor: 1, child: time),
        if (message.orderId != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.go('/orders/${message.orderId}'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.local_shipping, size: 16, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text('Fungua Order #${message.orderId}',
                      style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
      ]),
    );

    return GestureDetector(
      onLongPress: canDelete ? () => _confirmDelete(context) : null,
      child: Padding(
        padding: EdgeInsets.only(left: mine ? 48 : 8, right: mine ? 10 : 48),
        child: Row(
          mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine) ...[
              SizedBox(
                width: 32,
                child: showHeader
                    ? Padding(padding: const EdgeInsets.only(top: 6), child: Avatar(name: name, radius: 15))
                    : null,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(child: bubble),
          ],
        ),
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
