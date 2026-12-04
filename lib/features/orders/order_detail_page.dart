import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../core/supa.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    final me = ref.watch(myProfileProvider);
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};

    return Scaffold(
      appBar: AppBar(title: Text('Order #$orderId')),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(e),
        data: (o) {
          if (o == null) return const Center(child: Text('Order haipo au huna ruhusa ya kuiona'));
          final actions = o.actionsFor(me?.role ?? Role.staff);
          final wide = MediaQuery.sizeOf(context).width >= 900;
          final info = _Info(order: o, profiles: profiles, actions: actions);
          final activity = _Activity(orderId: o.id, profiles: profiles);
          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: ListView(padding: const EdgeInsets.all(8), children: [info])),
              const VerticalDivider(width: 1),
              Expanded(child: activity),
            ]);
          }
          return ListView(padding: const EdgeInsets.all(8), children: [
            info,
            SizedBox(height: 480, child: activity),
          ]);
        },
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.order, required this.profiles, required this.actions});
  final Order order;
  final Map<String, Profile> profiles;
  final List<OrderAction> actions;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = Theme.of(context).textTheme;
    Widget row(IconData i, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18),
            const SizedBox(width: 8),
            SizedBox(width: 90, child: Text(label, style: t.bodySmall)),
            Expanded(child: SelectableText(value)),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(o.customerName, style: t.titleLarge)),
              StatusChip(o.status),
            ]),
            const SizedBox(height: 8),
            row(Icons.phone, 'Simu', o.customerPhone),
            row(o.deliveryType == DeliveryType.mkoani ? Icons.directions_bus : Icons.two_wheeler, 'Aina',
                o.deliveryType.label),
            row(Icons.place, 'Mahali', o.destination.isEmpty ? '-' : o.destination),
            row(Icons.inventory_2, 'Mzigo', o.items),
            row(Icons.payments, 'Kiasi', tsh(o.amount)),
            if (o.notes.isNotEmpty) row(Icons.notes, 'Maelezo', o.notes),
            row(Icons.person, 'Imepostiwa', '${profiles[o.createdBy]?.displayName ?? '-'} • ${dateTime(o.createdAt)}'),
            if (o.assignedTo != null) row(Icons.badge, 'Mhusika', profiles[o.assignedTo!]?.displayName ?? '-'),
          ]),
        ),
      ),
      if (o.status == OrderStatus.shipped)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('Risiti ya mzigo', style: t.titleMedium),
                const Spacer(),
                if (o.smsStatus != null) SmsChip(o.smsStatus!),
              ]),
              const SizedBox(height: 8),
              row(Icons.directions_bus, 'Usafiri', o.transporter ?? '-'),
              if ((o.trackingNo ?? '').isNotEmpty) row(Icons.qr_code, 'Namba', o.trackingNo!),
              if (o.smsStatus == SmsStatus.failed && o.smsError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(o.smsError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              if (o.receiptPath != null) AttachmentImage(bucket: 'receipts', path: o.receiptPath!, maxHeight: 320),
            ]),
          ),
        ),
      if (actions.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in actions) _ActionButton(order: o, action: a),
          ]),
        ),
    ]);
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({required this.order, required this.action});
  final Order order;
  final OrderAction action;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _busy = false;

  Future<void> _run(Future<String?> Function() fn, String success) async {
    setState(() => _busy = true);
    try {
      final warning = await fn();
      if (!mounted) return;
      if (warning != null) {
        showSnack(context, warning, error: true);
      } else {
        showSnack(context, success);
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final (IconData icon, String label, bool primary) = switch (widget.action) {
      OrderAction.accept => (Icons.pan_tool_alt, 'Chukua order', true),
      OrderAction.startDelivery => (Icons.two_wheeler, 'Niko njiani', true),
      OrderAction.markDelivered => (Icons.check_circle, 'Imefika kwa mteja', true),
      OrderAction.ship => (Icons.receipt_long, 'Tuma mzigo + risiti', true),
      OrderAction.sendSms => (Icons.sms, 'Tuma SMS kwa mteja tena', true),
      OrderAction.edit => (Icons.edit, 'Hariri', false),
      OrderAction.cancel => (Icons.cancel, 'Futa order', false),
    };

    Future<void> onPressed() async {
      switch (widget.action) {
        case OrderAction.accept:
          await _run(() async {
            await Repo.accept(o.id);
            return null;
          }, 'Umechukua order #${o.id}');
        case OrderAction.startDelivery:
          await _run(() async {
            await Repo.startDelivery(o.id);
            return null;
          }, 'Safari njema!');
        case OrderAction.markDelivered:
          final note = await _ask(context, 'Imefika kwa mteja', 'Maelezo (mfano: amepokea mwenyewe)');
          if (note == null) return;
          await _run(() async {
            await Repo.markDelivered(o.id, note);
            return null;
          }, 'Order #${o.id} imekamilika');
        case OrderAction.ship:
          if (!context.mounted) return;
          final sent = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            builder: (_) => ShipSheet(order: o),
          );
          if (sent == true && context.mounted) showSnack(context, 'Mzigo umetumwa');
        case OrderAction.sendSms:
          await _run(() => Repo.sendReceiptSms(o.id), 'SMS imetumwa kwa ${o.customerPhone}');
        case OrderAction.edit:
          context.go('/orders/${o.id}/edit');
        case OrderAction.cancel:
          final reason = await _ask(context, 'Futa order #${o.id}?', 'Sababu');
          if (reason == null) return;
          await _run(() async {
            await Repo.cancel(o.id, reason);
            return null;
          }, 'Order imefutwa');
      }
    }

    final child = _busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(icon);
    return primary
        ? FilledButton.icon(onPressed: _busy ? null : onPressed, icon: child, label: Text(label))
        : OutlinedButton.icon(onPressed: _busy ? null : onPressed, icon: child, label: Text(label));
  }
}

Future<String?> _ask(BuildContext context, String title, String hint) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, decoration: InputDecoration(hintText: hint)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Ghairi')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Thibitisha')),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Tuma mzigo — Order #${widget.order.id}', style: Theme.of(context).textTheme.titleLarge),
        Text('${widget.order.customerName} • ${widget.order.destination}'),
        const SizedBox(height: 16),
        TextField(
          controller: _transporter,
          decoration: const InputDecoration(labelText: 'Basi / kampuni ya usafiri', prefixIcon: Icon(Icons.directions_bus)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tracking,
          decoration: const InputDecoration(labelText: 'Namba ya risiti / mzigo (si lazima)', prefixIcon: Icon(Icons.qr_code)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  final img = await pickImage(context);
                  if (img != null) setState(() => _receipt = img);
                },
          icon: Icon(_receipt == null ? Icons.photo_camera : Icons.check_circle),
          label: Text(_receipt == null ? 'Piga picha ya risiti' : 'Risiti imeambatishwa: ${_receipt!.name}'),
        ),
        const SizedBox(height: 8),
        Text('Mteja (${widget.order.customerPhone}) atapokea SMS yenye link ya risiti hii.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send),
          label: const Padding(padding: EdgeInsets.all(12), child: Text('Tuma na mjulishe mteja')),
        ),
      ]),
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

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    try {
      await Repo.addComment(widget.orderId, body);
      _text.clear();
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(orderEventsProvider(widget.orderId)).value ?? const <OrderEvent>[];
    final comments = ref.watch(orderCommentsProvider(widget.orderId)).value ?? const <OrderComment>[];
    final items = <(DateTime, Widget)>[
      for (final e in events)
        (
          e.createdAt,
          ListTile(
            dense: true,
            leading: Icon(_eventIcon(e.kind), size: 20),
            title: Text(e.note),
            subtitle: Text('${widget.profiles[e.userId]?.displayName ?? 'Mfumo'} • ${dateTime(e.createdAt)}'),
          ),
        ),
      for (final c in comments)
        (
          c.createdAt,
          ListTile(
            leading: Avatar(name: widget.profiles[c.userId]?.displayName ?? '?', radius: 16),
            title: Text(widget.profiles[c.userId]?.displayName ?? 'Mtumiaji',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${c.body}\n${dateTime(c.createdAt)}'),
            isThreeLine: true,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return Column(children: [
      const ListTile(title: Text('Historia na mjadala', style: TextStyle(fontWeight: FontWeight.bold))),
      Expanded(
        child: items.isEmpty
            ? const Center(child: Text('Bado hakuna kitu'))
            : ListView(children: [for (final i in items) i.$2]),
      ),
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _text,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(isDense: true, hintText: 'Andika kuhusu order hii...'),
            ),
          ),
          IconButton(onPressed: _send, icon: const Icon(Icons.send)),
        ]),
      ),
    ]);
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
