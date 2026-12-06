import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../core/supa.dart';
import '../../core/ux.dart';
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
  final _focus = FocusNode();
  XFile? _image;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Optimistic: ujumbe unaonekana mara moja (na alama ya saa), sanduku
  /// linasafishwa, kisha unatumwa nyuma. Ukishindwa, maandishi yanarudi.
  Future<void> _send() async {
    final body = _text.text.trim();
    final image = _image;
    if (body.isEmpty && image == null) return;
    final me = ref.read(myProfileProvider);
    final clientId = newClientId();
    final pending = ref.read(pendingMessagesProvider.notifier);
    String? thumb;
    if (image != null) thumb = tinyThumb(await image.readAsBytes());
    pending.add(
      Message(
        id: -DateTime.now().microsecondsSinceEpoch,
        channelId: widget.channelId,
        userId: me?.id ?? '',
        body: body,
        orderId: Message.findOrderRef(body),
        createdAt: DateTime.now(),
        clientId: clientId,
        thumb: thumb,
        pending: true,
      ),
    );
    _text.clear();
    setState(() => _image = null);
    _focus.requestFocus();
    try {
      await Repo.sendMessage(widget.channelId, body, clientId: clientId, image: image);
      // Ujumbe halisi ukishafika (realtime), nakala ya muda inaondolewa.
      Future.delayed(const Duration(seconds: 15), () => pending.remove(widget.channelId, clientId));
    } catch (e) {
      pending.remove(widget.channelId, clientId);
      if (!mounted) return;
      if (_text.text.isEmpty) _text.text = body;
      setState(() => _image ??= image);
      showSnack(context, 'Ujumbe haujatumwa: ${friendlyError(e)}', error: true);
    }
  }

  /// Enter = tuma, Shift+Enter = mstari mpya (kwenye kibodi halisi).
  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.enter && !HardwareKeyboard.instance.isShiftPressed) {
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final channel = ref.watch(channelsProvider).value?.where((c) => c.id == widget.channelId).firstOrNull;
    final hidden = ref.watch(hiddenMessagesProvider);
    final pending = ref.watch(pendingMessagesProvider)[widget.channelId] ?? const <Message>[];
    final messages = ref.watch(messagesProvider(widget.channelId)).whenData((live) {
      final seen = {for (final m in live) m.clientId};
      final waiting = pending.where((p) => !seen.contains(p.clientId));
      return [...live.where((m) => !hidden.contains(m.id)), ...waiting];
    });
    final hasKeyboard =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    final me = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('# ${channel?.name ?? ''}'),
            if ((channel?.description ?? '').isNotEmpty)
              Text(channel!.description, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
      backgroundColor: chatBackground(context),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const SkeletonBubbles(),
              error: (e, _) => ErrorView(e),
              data: (list) => list.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: BalancedText(
                          'Anzisha mazungumzo 👋 Taja order kwa #namba, mfano #12',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final idx = list.length - 1 - i;
                        final m = list[idx];
                        final prev = idx > 0 ? list[idx - 1] : null;
                        final newDay = prev == null || dayLabel(prev.createdAt) != dayLabel(m.createdAt);
                        final grouped =
                            !newDay && prev.userId == m.userId && m.createdAt.difference(prev.createdAt).inMinutes < 5;
                        return Column(
                          children: [
                            if (newDay) _DayDivider(dayLabel(m.createdAt)),
                            _MessageTile(
                              message: m,
                              author: profiles[m.userId],
                              showHeader: !grouped,
                              canDelete: !m.pending && (m.userId == me?.id || me?.isAdmin == true),
                              mine: m.userId == me?.id,
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: _image == null
                ? const SizedBox(width: double.infinity)
                : ListTile(
                    dense: true,
                    leading: const Icon(Icons.image),
                    title: Text(_image!.name, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      tooltip: 'Ondoa picha',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _image = null),
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Ambatisha picha',
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    onPressed: () async {
                      final img = await pickImage(context);
                      if (img != null) setState(() => _image = img);
                    },
                  ),
                  Expanded(
                    child: Focus(
                      onKeyEvent: hasKeyboard ? _onKey : null,
                      child: TextField(
                        controller: _text,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: hasKeyboard
                              ? 'Andika ujumbe  ·  Enter kutuma, Shift+Enter mstari mpya'
                              : 'Andika ujumbe',
                          hintMaxLines: 1,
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
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    tooltip: hasKeyboard ? 'Tuma (Enter)' : 'Tuma',
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
          decoration: smoothBox(
            color: dark ? const Color(0xFF2A2433) : Colors.white,
            radius: BorderRadius.circular(8),
            shadows: const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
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
    Color(0xFF4DD0C8),
    Color(0xFF8C9EFF),
    Color(0xFFFFAB66),
    Color(0xFFF48FB1),
    Color(0xFF81C784),
    Color(0xFF64B5F6),
    Color(0xFFCE93D8),
    Color(0xFFBCAAA4),
  ];

  static const _nameColors = [
    Color(0xFF0B7A75),
    Color(0xFF3949AB),
    Color(0xFFD35400),
    Color(0xFFAD1457),
    Color(0xFF2E7D32),
    Color(0xFF1565C0),
    Color(0xFF6A1B9A),
    Color(0xFF795548),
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
    final time = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          timeOnly(message.createdAt),
          style: theme.textTheme.bodySmall
              ?.merge(tabular)
              .copyWith(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
        ),
        if (mine) ...[
          const SizedBox(width: 3),
          // Saa = inatumwa (optimistic), tiki = seva imepokea.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              message.pending ? Icons.schedule : Icons.done,
              key: ValueKey(message.pending),
              size: 14,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: EdgeInsets.only(top: showHeader ? 6 : 2),
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 5),
      decoration: smoothBox(
        color: bubbleColor,
        radius: radius,
        shadows: const [BoxShadow(color: Color(0x14000000), blurRadius: 1.5, offset: Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!mine && showHeader)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: nameColor, fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                  if (author != null && author!.role != Role.staff) ...[
                    const SizedBox(width: 6),
                    Text(
                      author!.role.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (message.attachmentPath != null || (message.pending && message.thumb != null))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: AttachmentImage(bucket: 'attachments', path: message.attachmentPath, thumb: message.thumb),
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
                customBorder: smooth(8),
                onTap: () => context.go('/orders/${message.orderId}'),
                child: Container(
                  // Eneo la kugusa >= 44px hata kama maandishi ni madogo.
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_shipping, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Fungua Order #${message.orderId}',
                        style: tabular.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return GestureDetector(
      onLongPress: canDelete ? () => _delete(context) : null,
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
                    ? Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Avatar(name: name, radius: 15),
                      )
                    : null,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: AnimatedOpacity(
                opacity: message.pending ? 0.75 : 1,
                duration: const Duration(milliseconds: 200),
                child: bubble,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Hakuna "Una uhakika?": ujumbe unafichwa mara moja, na "Tendua" inaurudisha
  /// ndani ya sekunde 5. Usipotenduliwa, unafutwa kwenye seva.
  Future<void> _delete(BuildContext context) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final hidden = container.read(hiddenMessagesProvider.notifier);
    hidden.hide(message.id);
    await undoable(
      context,
      message: 'Ujumbe umefutwa',
      onUndo: () => hidden.show(message.id),
      commit: () async {
        try {
          await Repo.deleteMessage(message.id);
        } catch (e) {
          hidden.show(message.id);
          if (context.mounted) showSnack(context, friendlyError(e), error: true);
        }
      },
    );
  }
}
