import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/format.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../common.dart';
import '../home/command_menu.dart';
import 'order_widgets.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key, this.selectedId});

  /// Order iliyo wazi kwenye kidirisha cha kulia (skrini pana).
  final int? selectedId;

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
    final active = shown.where((o) => o.status == OrderStatus.accepted || o.status == OrderStatus.onTheWay).toList();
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
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(child: Text(label('Mpya', fresh.length), style: tabularSans)),
              Tab(child: Text(label('Zinaendelea', active.length), style: tabularSans)),
              const Tab(text: 'Zimekamilika'),
            ],
          ),
        ),
        floatingActionButton: role == Role.admin
            ? NoteButton(icon: Icons.add, label: 'Order mpya', onPressed: () => context.go('/orders/new'))
            : null,
        body: orders.when(
          loading: () => const SkeletonCards(),
          error: (e, _) => ErrorView(e),
          data: (_) {
            // Upana wa kusomeka kwenye skrini pana.
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  children: [
                    _Summary(all: all),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                isDense: true,
                                prefixIcon: Icon(Icons.search, size: 20),
                                hintText: 'Tafuta',
                              ),
                              onChanged: (v) => setState(() => _query = v.trim()),
                            ),
                          ),
                          if (role == Role.admin || role == Role.staff) ...[
                            const SizedBox(width: 8),
                            DropdownButton<DeliveryType?>(
                              value: _type,
                              underline: const SizedBox(),
                              borderRadius: BorderRadius.circular(12),
                              hint: const Text('Zote'),
                              onChanged: (v) => setState(() => _type = v),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('Zote')),
                                for (final t in DeliveryType.values) DropdownMenuItem(value: t, child: Text(t.label)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _OrderList(orders: fresh, selectedId: widget.selectedId, empty: 'Hakuna order mpya'),
                          _OrderList(orders: active, selectedId: widget.selectedId, empty: 'Hakuna order inayoendelea'),
                          _OrderList(orders: done, selectedId: widget.selectedId, empty: 'Bado hakuna iliyokamilika'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Muhtasari wa leo: vigae vitatu vya takwimu.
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
        .where((o) => (o.status == OrderStatus.delivered || o.status == OrderStatus.shipped) && isToday(o.updatedAt))
        .length;
    final value = todays.fold<double>(0, (a, o) => a + o.amount);
    final smsFailed = all.where((o) => o.smsStatus == SmsStatus.failed).length;
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    // Muhtasari wa leo: tarehe, kisha vigae vitatu vya takwimu ndani ya fremu moja.
    final date = DateFormat('EEEE, d MMMM', 'sw').format(today);
    final line = Theme.of(context).colorScheme.outlineVariant;
    Widget stat(String label, String value) => Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: display.copyWith(fontSize: 24, letterSpacing: -0.6, color: t.titleLarge?.color),
              ),
            ),
          ],
        ),
      ),
    );
    Widget divider() => Container(width: 1, height: 44, margin: const EdgeInsets.only(top: 14), color: line);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Leo, $date',
              style: t.bodyMedium?.copyWith(color: muted, fontWeight: FontWeight.w500),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat('Orders', '${todays.length}'),
                divider(),
                stat('Zimekamilika', '$completed'),
                divider(),
                stat('Thamani', tshCompact(value)),
              ],
            ),
          ),
          if (smsFailed > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10, left: 4),
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 16, color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 6),
                  Text(
                    '$smsFailed SMS zimeshindwa kutumwa',
                    style: t.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// TSh kwa ufupi kwa vigae: 85K, 1.03M.
String tshCompact(double v) {
  if (v >= 1e6) return 'TSh ${(v / 1e6).toStringAsFixed(v >= 1e7 ? 1 : 2)}M';
  if (v >= 1e3) return 'TSh ${(v / 1e3).toStringAsFixed(0)}K';
  return 'TSh ${v.toStringAsFixed(0)}';
}

class _OrderList extends ConsumerWidget {
  const _OrderList({required this.orders, required this.empty, this.selectedId});
  final List<Order> orders;
  final int? selectedId;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Callout(empty, size: 24, textAlign: TextAlign.center),
        ),
      );
    }
    final profiles = ref.watch(profilesProvider).value ?? const <String, Profile>{};
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final small = theme.textTheme.bodySmall?.merge(tabularSans).copyWith(color: theme.colorScheme.outline);
    // Orodha safi: mistari hafifu kati ya orders, hakuna kadi.
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const NoteRule(indent: 20),
      itemBuilder: (_, i) {
        final o = orders[i];
        final worker = o.assignedTo == null ? null : profiles[o.assignedTo!];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Material(
            color: o.id == selectedId ? theme.colorScheme.surfaceContainerHighest : Colors.transparent,
            shape: smooth(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go('/orders/${o.id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            o.customerName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(tsh(o.amount), style: display.copyWith(fontSize: 16, letterSpacing: -0.2)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [o.items, o.destination].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Chip inaruka hadi ukurasa wa order (view transition).
                        Hero(tag: 'order-status-${o.id}', child: StatusChip(o.status)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            ['#${o.id}', dateTime(o.createdAt), if (worker != null) worker.displayName].join(' · '),
                            overflow: TextOverflow.ellipsis,
                            style: small,
                          ),
                        ),
                        if (o.smsStatus != null) SmsChip(o.smsStatus!),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
