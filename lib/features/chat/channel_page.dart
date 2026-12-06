import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'channel_status.dart';
import '../home/split_view.dart';
import '../../core/format.dart';
import '../../core/supa.dart';
import '../../core/theme.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../../models/chat.dart';
import '../../models/order.dart';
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
    Haptics.sent();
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
        automaticallyImplyLeading: !SplitScope.of(context),
        titleSpacing: SplitScope.of(context) ? 16 : 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                ),
              ),
              child: Text(
                (channel?.name ?? '').isEmpty ? '' : channel!.name.characters.first.toUpperCase(),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(capFirst(channel?.name ?? ''), overflow: TextOverflow.ellipsis),
                  _ChannelSubtitle(
                    channelId: widget.channelId,
                    name: channel?.name ?? '',
                    description: channel?.description ?? '',
                  ),
                ],
              ),
            ),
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
                        child: Callout(
                          'Anzisha mazungumzo 👋 Taja order kwa #namba, mfano #12',
                          size: 24,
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
          // Sehemu ya kuandika: paneli moja yenye kona za mviringo inayoelea chini.
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: Tone.of(context).card,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  shadows: const [BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 4))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: _image == null
                          ? const SizedBox(width: double.infinity)
                          : ListTile(
                              dense: true,
                              leading: const Icon(Icons.image_outlined),
                              title: Text(_image!.name, overflow: TextOverflow.ellipsis),
                              trailing: IconButton(
                                tooltip: 'Ondoa picha',
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() => _image = null),
                              ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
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
                                onChanged: (_) => ref.read(typingRoomProvider(widget.channelId)).ping(),
                                decoration: InputDecoration(
                                  hintText: hasKeyboard
                                      ? 'Andika ujumbe  ·  Enter kutuma, Shift+Enter mstari mpya'
                                      : 'Andika ujumbe',
                                  hintMaxLines: 1,
                                  isDense: true,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filled(
                            tooltip: hasKeyboard ? 'Tuma (Enter)' : 'Tuma',
                            style: IconButton.styleFrom(shape: smooth(12)),
                            onPressed: _send,
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
    // Lebo ya siku katikati, kijivu tulivu.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(child: Callout(label, size: 21, color: Theme.of(context).colorScheme.outline)),
    );
  }
}

/// Rangi ya nyuma ya chat: ileile ya ukurasa (minimalist).
Color chatBackground(BuildContext context) => Tone.of(context).bg;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = author?.displayName ?? 'Mtumiaji';
    final tone = Tone.of(context);
    final bubbleColor = mine ? tone.mine : tone.card;
    final maxWidth = (MediaQuery.sizeOf(context).width * 0.78).clamp(0.0, 520.0);
    const r = Radius.circular(14);
    final radius = BorderRadius.only(
      topLeft: !mine && showHeader ? const Radius.circular(4) : r,
      topRight: mine && showHeader ? const Radius.circular(4) : r,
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
      // Wengine = weupe wenye mstari hafifu, wewe = rangi ya joto hafifu.
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: radius,
        border: mine ? null : Border.all(color: tone.line),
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
                      style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600, fontSize: 13.5),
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
                customBorder: smooth(12),
                onTap: () => context.go('/orders/${message.orderId}'),
                child: Container(
                  // Eneo la kugusa >= 44px hata kama maandishi ni madogo.
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: ShapeDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_shipping_outlined, size: 16, color: theme.colorScheme.primary),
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

/// Mstari chini ya jina la channel: "Asha anaandika…" mtu akiandika, la sivyo
/// hali ya kazi ya sasa (orders zinazosubiri, njiani, SMS zilizoshindwa).
class _ChannelSubtitle extends ConsumerWidget {
  const _ChannelSubtitle({required this.channelId, required this.name, required this.description});
  final int channelId;
  final String name;
  final String description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final base = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, color: scheme.onSurfaceVariant);
    final orders = ref.watch(visibleOrdersProvider).value ?? const <Order>[];
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    final room = ref.watch(typingRoomProvider(channelId));
    final parts = channelStatus(name, orders, DateTime.now());

    Widget status() {
      if (parts == null) {
        if (description.isEmpty) return const SizedBox.shrink();
        return Text(description, maxLines: 1, overflow: TextOverflow.ellipsis, style: base);
      }
      final spans = <InlineSpan>[];
      for (final (i, p) in parts.indexed) {
        if (i > 0) spans.add(const TextSpan(text: '  ·  '));
        spans.add(
          TextSpan(
            text: p.text,
            style: p.alert ? TextStyle(color: scheme.error, fontWeight: FontWeight.w500) : null,
          ),
        );
      }
      return Text.rich(
        TextSpan(children: spans),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: base.merge(tabularSans),
      );
    }

    return ValueListenableBuilder<Set<String>>(
      valueListenable: room.typing,
      builder: (context, ids, _) {
        final label = typingLabel([for (final id in ids) (profiles[id]?.displayName ?? 'Mtu').split(' ').first]);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
          child: label == null
              ? KeyedSubtree(key: const ValueKey('status'), child: status())
              : Text(
                  label,
                  key: const ValueKey('typing'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base.copyWith(color: scheme.primary, fontStyle: FontStyle.italic),
                ),
        );
      },
    );
  }
}
