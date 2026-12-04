import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../common.dart';
import 'order_widgets.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  String _query = '';
  DeliveryType? _type;

  bool _matches(Order o) {
    if (_type != null && o.deliveryType != _type) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return '#${o.id}'.contains(q) ||
        o.customerName.toLowerCase().contains(q) ||
        o.customerPhone.contains(q) ||
        o.destination.toLowerCase().contains(q) ||
        o.items.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider);
    final orders = ref.watch(ordersProvider);
    final role = me?.role ?? Role.staff;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Orders'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [Tab(text: 'Mpya'), Tab(text: 'Zinaendelea'), Tab(text: 'Zimekamilika')],
          ),
        ),
        floatingActionButton: role == Role.admin
            ? FloatingActionButton.extended(
                onPressed: () => context.go('/orders/new'),
                icon: const Icon(Icons.add),
                label: const Text('Order mpya'),
              )
            : null,
        body: orders.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(e),
          data: (all) {
            final list = all.where(_matches).toList();
            final fresh = list.where((o) => o.status == OrderStatus.newOrder).toList();
            final active = list
                .where((o) => o.status == OrderStatus.accepted || o.status == OrderStatus.onTheWay)
                .toList();
            final done = list.where((o) => o.status.isDone).toList();
            return Column(children: [
              _Summary(all: all),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Tafuta mteja, simu, #namba, mkoa...',
                      ),
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                  ),
                  if (role == Role.admin || role == Role.staff) ...[
                    const SizedBox(width: 8),
                    DropdownButton<DeliveryType?>(
                      value: _type,
                      hint: const Text('Zote'),
                      onChanged: (v) => setState(() => _type = v),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Zote')),
                        for (final t in DeliveryType.values) DropdownMenuItem(value: t, child: Text(t.label)),
                      ],
                    ),
                  ],
                ]),
              ),
              Expanded(
                child: TabBarView(children: [
                  _OrderList(orders: fresh, empty: 'Hakuna order mpya'),
                  _OrderList(orders: active, empty: 'Hakuna order inayoendelea'),
                  _OrderList(orders: done, empty: 'Bado hakuna iliyokamilika'),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.all});
  final List<Order> all;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    bool isToday(DateTime d) {
      final l = d.toLocal();
      return l.year == today.year && l.month == today.month && l.day == today.day;
    }

    final todays = all.where((o) => isToday(o.createdAt) && o.status != OrderStatus.cancelled).toList();
    final completedToday = all.where((o) =>
        (o.status == OrderStatus.delivered || o.status == OrderStatus.shipped) && isToday(o.updatedAt));
    final value = todays.fold<double>(0, (a, o) => a + o.amount);
    final smsFailed = all.where((o) => o.smsStatus == SmsStatus.failed).length;

    Widget tile(String label, String value, IconData icon, [Color? color]) => SizedBox(
          width: 150,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(height: 4),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
      child: Row(children: [
        tile('Orders leo', '${todays.length}', Icons.receipt_long),
        tile('Zimekamilika leo', '${completedToday.length}', Icons.check_circle, Colors.green),
        tile('Thamani leo', tshShort(value), Icons.payments),
        if (smsFailed > 0) tile('SMS zimeshindwa', '$smsFailed', Icons.sms_failed, Colors.red),
      ]),
    );
  }
}

class _OrderList extends ConsumerWidget {
  const _OrderList({required this.orders, required this.empty});
  final List<Order> orders;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (orders.isEmpty) return Center(child: Text(empty));
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: orders.length,
      itemBuilder: (_, i) {
        final o = orders[i];
        final worker = o.assignedTo == null ? null : profiles[o.assignedTo!];
        return Card(
          child: InkWell(
            onTap: () => context.go('/orders/${o.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('#${o.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Icon(o.deliveryType == DeliveryType.mkoani ? Icons.directions_bus : Icons.two_wheeler,
                      size: 16),
                  const SizedBox(width: 4),
                  Text(o.deliveryType.label),
                  const Spacer(),
                  StatusChip(o.status),
                ]),
                const SizedBox(height: 6),
                Text(o.customerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(o.items, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.place, size: 14),
                  const SizedBox(width: 2),
                  Expanded(child: Text(o.destination, overflow: TextOverflow.ellipsis)),
                  Text(tsh(o.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Text(dateTime(o.createdAt), style: Theme.of(context).textTheme.bodySmall),
                  if (worker != null) ...[
                    const SizedBox(width: 8),
                    Text('• ${worker.displayName}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                  const Spacer(),
                  if (o.smsStatus != null) SmsChip(o.smsStatus!),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}
