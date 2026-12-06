import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../common.dart';
import '../home/command_menu.dart';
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
    final orders = ref.watch(visibleOrdersProvider);
    final role = me?.role ?? Role.staff;

    final all = orders.value ?? const <Order>[];
    final shown = all.where(_matches).toList();
    final fresh = shown.where((o) => o.status == OrderStatus.newOrder).toList();
    final active = shown
        .where((o) => o.status == OrderStatus.accepted || o.status == OrderStatus.onTheWay)
        .toList();
    final done = shown.where((o) => o.status.isDone).toList();
    String label(String name, int n) => n == 0 ? name : '$name ($n)';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Orders'),
          actions: [
            IconButton(
              tooltip: 'Tafuta (${shortcutLabel('K')})',
              icon: const Icon(Icons.search),
              onPressed: () => openCommandMenu(context),
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(child: Text(label('Mpya', fresh.length), style: tabular)),
              Tab(child: Text(label('Zinaendelea', active.length), style: tabular)),
              const Tab(text: 'Zimekamilika'),
            ],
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
          loading: () => const SkeletonCards(),
          error: (e, _) => ErrorView(e),
          data: (_) {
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

/// Muhtasari wa leo: namba moja kubwa, nyingine kama mstari mmoja.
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
    final completed = all
        .where((o) =>
            (o.status == OrderStatus.delivered || o.status == OrderStatus.shipped) && isToday(o.updatedAt))
        .length;
    final value = todays.fold<double>(0, (a, o) => a + o.amount);
    final smsFailed = all.where((o) => o.smsStatus == SmsStatus.failed).length;
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${todays.length}',
            style: t.displaySmall?.merge(tabular).copyWith(fontWeight: FontWeight.w700, height: 1)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('orders leo', style: t.titleSmall),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: '$completed zimekamilika · ${tsh(value)}'),
                if (smsFailed > 0)
                  TextSpan(
                    text: ' · $smsFailed SMS zimeshindwa',
                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600),
                  ),
              ]),
              style: t.bodySmall?.merge(tabular).copyWith(color: muted),
            ),
          ]),
        ),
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
    if (orders.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(32), child: BalancedText(empty, textAlign: TextAlign.center)));
    }
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: orders.length,
      itemBuilder: (_, i) {
        final o = orders[i];
        final worker = o.assignedTo == null ? null : profiles[o.assignedTo!];
        final muted = Theme.of(context).colorScheme.onSurfaceVariant;
        final small = Theme.of(context).textTheme.bodySmall?.merge(tabular).copyWith(color: muted);
        return Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.go('/orders/${o.id}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(o.customerName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  // Chip inaruka hadi ukurasa wa order (view transition).
                  Hero(tag: 'order-status-${o.id}', child: StatusChip(o.status)),
                ]),
                const SizedBox(height: 2),
                Text(o.items, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted)),
                const SizedBox(height: 10),
                Row(children: [
                  Icon(o.deliveryType == DeliveryType.mkoani ? Icons.directions_bus : Icons.two_wheeler,
                      size: 16, color: muted),
                  const SizedBox(width: 6),
                  Expanded(child: Text(o.destination, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Text(tsh(o.amount), style: tabular.copyWith(fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Text(
                      ['#${o.id}', dateTime(o.createdAt), if (worker != null) worker.displayName].join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                  ),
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
