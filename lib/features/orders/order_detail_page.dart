import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../home/split_view.dart';
import '../../core/format.dart';
import '../../core/supa.dart';
import '../../core/theme.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../chat/attachment_image.dart';
import '../common.dart';
import 'order_widgets.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final int orderId;

  static const _menuActions = {OrderAction.edit, OrderAction.cancel};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    final me = ref.watch(myProfileProvider);
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    final o = order.value;
    final actions = o?.actionsFor(me?.role ?? Role.staff) ?? const <OrderAction>[];
    final main = actions.where((a) => !_menuActions.contains(a)).toList();
    final menu = actions.where(_menuActions.contains).toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !SplitScope.of(context),
        title: Text('Order #$orderId'),
        actions: [
          if (o != null && menu.isNotEmpty)
            PopupMenuButton<OrderAction>(
              onSelected: (a) => runOrderAction(context, o, a),
              itemBuilder: (_) => [
                for (final a in menu)
                  PopupMenuItem(
                    value: a,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(actionLook(a).$1),
                      title: Text(actionLook(a).$2),
                    ),
                  ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: o == null || main.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    for (var i = 0; i < main.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        flex: 1,
                        child: _ActionButton(order: o, action: main[i], primary: i == 0),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      body: order.when(
        loading: () => const SkeletonCards(count: 2),
        error: (e, _) => ErrorView(e),
        data: (o) {
          if (o == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: BalancedText('Order haipo au huna ruhusa ya kuiona', textAlign: TextAlign.center),
              ),
            );
          }
          final wide = MediaQuery.sizeOf(context).width >= 900;
          final info = _Info(order: o, profiles: profiles);
          final activity = _Activity(orderId: o.id, profiles: profiles);
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.all(8), children: [info]),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: activity),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              info,
              SizedBox(height: 480, child: activity),
            ],
          );
        },
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.order, required this.profiles});
  final Order order;
  final Map<String, Profile> profiles;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final faint = Theme.of(context).colorScheme.outline;
    // Kila taarifa: ikoni nyepesi, lebo ndogo juu, thamani chini.
    Widget fact(IconData i, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(i, size: 18, color: faint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.bodySmall?.copyWith(color: muted)),
                const SizedBox(height: 1),
                SelectableText(value, style: t.bodyLarge?.merge(tabularSans).copyWith(fontSize: 15.5)),
              ],
            ),
          ),
        ],
      ),
    );

    final worker = o.assignedTo == null ? null : profiles[o.assignedTo!];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NoteCard(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(o.customerName, style: t.headlineSmall?.copyWith(fontSize: 24))),
                    const SizedBox(width: 8),
                    Hero(tag: 'order-status-${o.id}', child: StatusChip(o.status)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${o.deliveryType.label} · imepostiwa na ${profiles[o.createdBy]?.displayName ?? '-'}, ${dateTime(o.createdAt)}',
                  style: t.bodySmall?.merge(tabularSans).copyWith(color: muted),
                ),
                const SizedBox(height: 14),
                Text(tsh(o.amount), style: t.headlineMedium?.merge(display).copyWith(fontSize: 28)),
                const SizedBox(height: 10),
                const NoteRule(),
                const SizedBox(height: 6),
                fact(Icons.inventory_2_outlined, 'Bidhaa', o.items),
                fact(Icons.phone_outlined, 'Simu ya mteja', o.customerPhone),
                fact(
                  o.deliveryType == DeliveryType.mkoani ? Icons.directions_bus_outlined : Icons.place_outlined,
                  o.deliveryType == DeliveryType.mkoani ? 'Inakwenda' : 'Mahali',
                  o.destination.isEmpty ? '-' : o.destination,
                ),
                if (worker != null) fact(Icons.badge_outlined, 'Anaishughulikia', worker.displayName),
                // Maelezo ya admin, pamoja na ikoni ndogo.
                if (o.notes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.sticky_note_2_outlined, size: 18, color: faint),
                        const SizedBox(width: 14),
                        Expanded(child: Callout(o.notes, size: 22, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (o.status == OrderStatus.shipped)
          NoteCard(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Risiti ya mzigo', style: t.titleLarge?.copyWith(fontSize: 19))),
                      if (o.smsStatus != null) SmsChip(o.smsStatus!),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [o.transporter ?? '-', if ((o.trackingNo ?? '').isNotEmpty) o.trackingNo!].join(' · '),
                    style: t.bodyMedium?.copyWith(color: muted),
                  ),
                  if (o.smsStatus == SmsStatus.failed && o.smsError != null)
                    Padding(padding: const EdgeInsets.only(top: 6), child: Callout(o.smsError!, red: true, size: 19)),
                  if (o.receiptPath != null) ...[
                    const SizedBox(height: 12),
                    AttachmentImage(bucket: 'receipts', path: o.receiptPath!, thumb: o.receiptThumb, maxHeight: 320),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

(IconData, String) actionLook(OrderAction a) => switch (a) {
  OrderAction.accept => (Icons.pan_tool_alt, 'Chukua order'),
  OrderAction.startDelivery => (Icons.two_wheeler, 'Niko njiani'),
  OrderAction.markDelivered => (Icons.check_circle, 'Imefika'),
  OrderAction.ship => (Icons.receipt_long, 'Tuma mzigo'),
  OrderAction.sendSms => (Icons.sms, 'Tuma SMS tena'),
  OrderAction.edit => (Icons.edit, 'Hariri order'),
  OrderAction.cancel => (Icons.cancel, 'Sitisha order'),
};

/// Inafanya hatua ya order na kuonyesha matokeo. Inarudisha baada ya kumaliza.
///
/// Optimistic: hali mpya (mf. "Imechukuliwa") inaonekana mara moja kwenye
/// skrini zote; seva ikikataa, inarudi ilivyokuwa na kosa linaonyeshwa.
Future<void> runOrderAction(BuildContext context, Order o, OrderAction action) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final overrides = container.read(orderOverridesProvider.notifier);
  final myId = container.read(myProfileProvider)?.id;

  Future<void> run(Future<String?> Function() fn, String success) async {
    try {
      final warning = await fn();
      warning == null ? Haptics.success() : Haptics.error();
      if (!context.mounted) return;
      showSnack(context, warning ?? success, error: warning != null);
    } catch (e) {
      Haptics.error();
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> optimistic(OrderStatus next, Future<void> Function() call, String success) async {
    overrides.set(o.id, next, assignedTo: o.assignedTo ?? myId);
    Haptics.success(); // mabadiliko yanaonekana mara moja, mtetemo pamoja nayo
    try {
      await call();
      if (context.mounted) showSnack(context, success);
      // Data halisi (realtime) ikishafika, tunaacha kuifunika.
      Future.delayed(const Duration(seconds: 10), () => overrides.clear(o.id));
    } catch (e) {
      overrides.clear(o.id); // rudisha ilivyokuwa
      Haptics.error();
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  switch (action) {
    case OrderAction.accept:
      await optimistic(OrderStatus.accepted, () => Repo.accept(o.id), 'Umechukua order #${o.id}');
    case OrderAction.startDelivery:
      await optimistic(OrderStatus.onTheWay, () => Repo.startDelivery(o.id), 'Order #${o.id} iko njiani');
    case OrderAction.markDelivered:
      final note = await _ask(context, 'Imefika kwa mteja', 'Maelezo (mfano: amepokea mwenyewe)', 'Hifadhi');
      if (note == null || !context.mounted) return;
      await optimistic(OrderStatus.delivered, () => Repo.markDelivered(o.id, note), 'Order #${o.id} imekamilika');
    case OrderAction.ship:
      final sent = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ShipSheet(order: o),
      );
      if (sent == true && context.mounted) showSnack(context, 'Mzigo umetumwa');
    case OrderAction.sendSms:
      await run(() => Repo.sendReceiptSms(o.id), 'SMS imetumwa kwa ${o.customerPhone}');
    case OrderAction.edit:
      context.go('/orders/${o.id}/edit');
    case OrderAction.cancel:
      // Hakuna "Una uhakika?": tunauliza sababu tu, kisha order inaonekana
      // imesitishwa mara moja na "Tendua" inapatikana kwa sekunde 5.
      final reason = await _ask(context, 'Sababu ya kusitisha order #${o.id}', 'Mfano: mteja ameghairi', 'Sitisha');
      if (reason == null || !context.mounted) return;
      overrides.set(o.id, OrderStatus.cancelled);
      await undoable(
        context,
        message: 'Order #${o.id} imesitishwa',
        onUndo: () => overrides.clear(o.id),
        commit: () async {
          try {
            await Repo.cancel(o.id, reason);
            Future.delayed(const Duration(seconds: 10), () => overrides.clear(o.id));
          } catch (e) {
            overrides.clear(o.id);
            if (context.mounted) showSnack(context, friendlyError(e), error: true);
          }
        },
      );
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({required this.order, required this.action, required this.primary});
  final Order order;
  final OrderAction action;
  final bool primary;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = actionLook(widget.action);
    Future<void> onPressed() async {
      setState(() => _busy = true);
      await runOrderAction(context, widget.order, widget.action);
      if (mounted) setState(() => _busy = false);
    }

    // Hakuna spinner: kitendo kinaonekana mara moja (optimistic). _busy
    // inazuia tu kubonyeza mara mbili wakati dialog/sheet iko wazi.
    return NoteButton(
      icon: icon,
      label: _busy && widget.action == OrderAction.sendSms ? 'Inatuma…' : label,
      filled: widget.primary,
      expand: true,
      onPressed: _busy ? null : onPressed,
    );
  }
}

Future<String?> _ask(BuildContext context, String title, String hint, String ok) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(d, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Ghairi')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text), child: Text(ok)),
      ],
    ),
  );
}

/// Shipping: andika usafiri, piga picha ya risiti, tuma. Mteja anapata SMS yenye link ya risiti.
class ShipSheet extends StatefulWidget {
  const ShipSheet({super.key, required this.order});
  final Order order;

  @override
  State<ShipSheet> createState() => _ShipSheetState();
}

class _ShipSheetState extends State<ShipSheet> {
  final _transporter = TextEditingController();
  final _tracking = TextEditingController();
  XFile? _receipt;
  bool _busy = false;

  /// Moja kwa kila sheet: "Tuma" ikibonyezwa mara mbili au kujaribiwa tena,
  /// risiti na mark_shipped zinatambua ni ombi lilelile.
  final _clientId = newClientId();

  @override
  void dispose() {
    _transporter.dispose();
    _tracking.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_transporter.text.trim().isEmpty || _receipt == null) {
      showSnack(context, 'Andika usafiri na ambatisha picha ya risiti', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final smsError = await Repo.ship(
        orderId: widget.order.id,
        transporter: _transporter.text,
        trackingNo: _tracking.text,
        receipt: _receipt!,
        clientId: _clientId,
      );
      if (!mounted) return;
      if (smsError != null) showSnack(context, 'Mzigo umetumwa, lakini SMS imeshindwa: $smsError', error: true);
      Navigator.pop(context, smsError == null);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sheet inafungwa kwa kuivuta chini (drag handle juu, kutoka kwenye theme).
    // SafeArea: vitufe havifunikwi na home bar/notch.
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tuma mzigo wa order #${widget.order.id}', style: Theme.of(context).textTheme.titleLarge),
            Text('${widget.order.customerName} · ${widget.order.destination}'),
            const SizedBox(height: 16),
            TextField(
              controller: _transporter,
              decoration: const InputDecoration(
                labelText: 'Basi / kampuni ya usafiri',
                prefixIcon: Icon(Icons.directions_bus),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tracking,
              decoration: const InputDecoration(
                labelText: 'Namba ya risiti / mzigo (si lazima)',
                prefixIcon: Icon(Icons.qr_code),
              ),
            ),
            const SizedBox(height: 12),
            NoteButton(
              filled: false,
              expand: true,
              icon: _receipt == null ? Icons.photo_camera : Icons.check_circle,
              label: _receipt == null ? 'Piga picha ya risiti' : 'Risiti imeambatishwa: ${_receipt!.name}',
              onPressed: _busy
                  ? null
                  : () async {
                      final img = await pickImage(context);
                      if (img != null) setState(() => _receipt = img);
                    },
            ),
            const SizedBox(height: 8),
            Text(
              'Mteja (${widget.order.customerPhone}) atapokea SMS yenye link ya risiti hii.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            NoteButton(
              expand: true,
              icon: Icons.send,
              label: _busy ? 'Inatuma…' : 'Tuma na mjulishe mteja',
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Historia ya order + mjadala wa timu kuhusu order hii.
class _Activity extends ConsumerStatefulWidget {
  const _Activity({required this.orderId, required this.profiles});
  final int orderId;
  final Map<String, Profile> profiles;

  @override
  ConsumerState<_Activity> createState() => _ActivityState();
}

class _ActivityState extends ConsumerState<_Activity> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Optimistic: maoni yanaonekana mara moja; yakishindwa, maandishi yanarudi.
  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    final clientId = newClientId();
    final pending = ref.read(pendingCommentsProvider.notifier);
    pending.add(
      widget.orderId,
      OrderComment(
        id: -1,
        userId: ref.read(myProfileProvider)?.id ?? '',
        body: body,
        createdAt: DateTime.now(),
        clientId: clientId,
        pending: true,
      ),
    );
    _text.clear();
    try {
      await Repo.addComment(widget.orderId, body, clientId: clientId);
      Future.delayed(const Duration(seconds: 15), () => pending.remove(widget.orderId, clientId));
    } catch (e) {
      pending.remove(widget.orderId, clientId);
      if (!mounted) return;
      if (_text.text.isEmpty) _text.text = body;
      showSnack(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(orderEventsProvider(widget.orderId)).value ?? const <OrderEvent>[];
    final live = ref.watch(orderCommentsProvider(widget.orderId)).value ?? const <OrderComment>[];
    final seen = {for (final c in live) c.clientId};
    final comments = [
      ...live,
      ...?ref.watch(pendingCommentsProvider)[widget.orderId]?.where((c) => !seen.contains(c.clientId)),
    ];
    final items = <(DateTime, Widget)>[
      for (final e in events)
        (
          e.createdAt,
          ListTile(
            dense: true,
            leading: Icon(_eventIcon(e.kind), size: 20),
            title: Text(e.note),
            subtitle: Text(
              '${widget.profiles[e.userId]?.displayName ?? 'Mfumo'} · ${dateTime(e.createdAt)}',
              style: tabularSans,
            ),
          ),
        ),
      for (final c in comments)
        (
          c.createdAt,
          ListTile(
            leading: Avatar(name: widget.profiles[c.userId]?.displayName ?? '?', radius: 16),
            title: Text(
              widget.profiles[c.userId]?.displayName ?? 'Mtumiaji',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${c.body}\n${c.pending ? 'Inatumwa…' : dateTime(c.createdAt)}', style: tabularSans),
            isThreeLine: true,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return Column(
      children: [
        const ListTile(
          title: Text(
            'Historia na mjadala',
            style: TextStyle(fontFamily: serif, fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Callout('Bado hakuna historia wala maoni', size: 22))
              : ListView(children: [for (final i in items) i.$2]),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(isDense: true, hintText: 'Andika kuhusu order hii'),
                ),
              ),
              IconButton(tooltip: 'Tuma', onPressed: _send, icon: const Icon(Icons.send)),
            ],
          ),
        ),
      ],
    );
  }

  IconData _eventIcon(String kind) => switch (kind) {
    'created' => Icons.add_circle_outline,
    'accepted' => Icons.pan_tool_alt,
    'on_the_way' => Icons.two_wheeler,
    'delivered' => Icons.check_circle,
    'shipped' => Icons.directions_bus,
    'sms_sent' => Icons.mark_chat_read,
    'sms_failed' => Icons.sms_failed,
    'cancelled' => Icons.cancel,
    _ => Icons.circle,
  };
}
