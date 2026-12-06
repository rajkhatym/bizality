import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../common.dart';
import 'order_widgets.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key, this.selectedId});

  /// Order iliyo wazi kwenye kidirisha cha kulia (skrini pana).
  final int? selectedId;

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

enum _Filter {
  fresh('Mpya'),
  active('Zinaendelea'),
  done('Zimekamilika');

  const _Filter(this.label);
  final String label;

  bool test(Order o) => switch (this) {
    fresh => o.status == OrderStatus.newOrder,
    active => o.status == OrderStatus.accepted || o.status == OrderStatus.onTheWay,
    done => o.status.isDone,
  };
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  String _query = '';
  DeliveryType? _type;
  _Filter _filter = _Filter.fresh;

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
    int count(_Filter f) => shown.where(f.test).length;
    final list = shown.where(_filter.test).toList();
    final t = Tone.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: role == Role.admin
          // Juu ya menyu ya chini ya simu (body inapita nyuma yake).
          ? Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              child: NoteButton(flyingPlane: true, label: 'Order mpya', onPressed: () => context.go('/orders/new')),
            )
          : null,
      body: orders.when(
        loading: () => const SkeletonCards(),
        error: (e, _) => ErrorView(e),
        data: (_) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Summary(all: all)),
                // Tafuta + kichujio cha aina (mjini/mikoani).
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              prefixIcon: Icon(Icons.search_rounded, color: t.pen),
                              hintText: 'Tafuta order',
                            ),
                            onChanged: (v) => setState(() => _query = v.trim()),
                          ),
                        ),
                        if (role == Role.admin || role == Role.staff) ...[
                          const SizedBox(width: 10),
                          _TypeFilter(value: _type, onChanged: (v) => setState(() => _type = v)),
                        ],
                      ],
                    ),
                  ),
                ),
                // Vibonge vya hali: Mpya / Zinaendelea / Zimekamilika.
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final f in _Filter.values)
                          _Pill(
                            label: f == _Filter.done || count(f) == 0 ? f.label : '${f.label} (${count(f)})',
                            selected: f == _filter,
                            onTap: () {
                              Haptics.tap();
                              setState(() => _filter = f);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                if (list.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
                      child: Text(
                        switch (_filter) {
                          _Filter.fresh => 'Hakuna order mpya',
                          _Filter.active => 'Hakuna order inayoendelea',
                          _Filter.done => 'Bado hakuna iliyokamilika',
                        },
                        textAlign: TextAlign.center,
                        style: TextStyle(color: t.muted),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, i) => OrderCard(order: list[i], selected: list[i].id == widget.selectedId),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kibonge cha kuchuja: kijivu-bluu, kilichochaguliwa ni navy.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    return Material(
      color: selected ? Tone.navy : t.hover,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: tabularSans.copyWith(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? Colors.white : t.ink,
          ),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9), child: Text(label)),
        ),
      ),
    );
  }
}

/// Kitufe cha mraba chenye menyu: Zote / Mjini / Mikoani.
class _TypeFilter extends StatelessWidget {
  const _TypeFilter({required this.value, required this.onChanged});
  final DeliveryType? value;
  final ValueChanged<DeliveryType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    return PopupMenuButton<DeliveryType?>(
      tooltip: 'Aina ya delivery',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        const PopupMenuItem(value: null, child: Text('Zote')),
        for (final d in DeliveryType.values) PopupMenuItem(value: d, child: Text(d.label)),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: value == null ? t.card : t.hover,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.line, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, size: 20, color: t.pen),
            if (value != null) ...[
              const SizedBox(width: 6),
              Text(
                value!.label,
                style: TextStyle(fontWeight: FontWeight.w600, color: t.pen),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kadi ya muhtasari: navy, mistari ya mwanga kwa mshazari, takwimu mbili kubwa.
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

    final active = all.where((o) => o.status == OrderStatus.accepted || o.status == OrderStatus.onTheWay).length;
    final waiting = all.where((o) => o.status == OrderStatus.newOrder).length;
    final todays = all.where((o) => isToday(o.createdAt) && o.status != OrderStatus.cancelled).toList();
    final value = todays.fold<double>(0, (a, o) => a + o.amount);
    final smsFailed = all.where((o) => o.smsStatus == SmsStatus.failed).length;
    final error = Theme.of(context).colorScheme.error;
    String two(int n) => n.toString().padLeft(2, '0');

    Widget stat(IconData icon, String label, int n) => Expanded(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF4A51C).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFFF4A51C), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  two(n),
                  style: display.copyWith(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, height: 1.1),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: _Sheen(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                child: Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          stat(Icons.local_shipping_rounded, 'Zinaendelea', active),
                          Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                            color: Colors.white24,
                          ),
                          stat(Icons.inventory_2_rounded, 'Zinasubiri', waiting),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(height: 1, color: Colors.white12),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'Leo: ${todays.length} orders',
                          style: tabularSans.copyWith(color: Colors.white70, fontSize: 13),
                        ),
                        const Spacer(),
                        Text(
                          tsh(value),
                          style: tabularSans.copyWith(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (smsFailed > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12, left: 2),
              child: Row(
                children: [
                  Icon(Icons.error_rounded, size: 17, color: error),
                  const SizedBox(width: 6),
                  Text(
                    '$smsFailed SMS zimeshindwa kutumwa',
                    style: TextStyle(color: error, fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Mandhari ya navy yenye mikanda ya mwanga kwa mshazari.
class _Sheen extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2680), Tone.navy, Color(0xFF1B1858)],
        ).createShader(r),
    );
    final band = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (final (x, w) in [(0.08, 0.10), (0.24, 0.18), (0.55, 0.07)]) {
      final left = size.width * x;
      final width = size.width * w;
      canvas.drawPath(
        Path()
          ..moveTo(left + size.height * 0.6, 0)
          ..lineTo(left + width + size.height * 0.6, 0)
          ..lineTo(left + width, size.height)
          ..lineTo(left, size.height)
          ..close(),
        band,
      );
    }
  }

  @override
  bool shouldRepaint(_Sheen old) => false;
}

/// Kadi ya order: Mteja → Kwenda pamoja na ikoni ya usafiri, namba ya order,
/// na upande wa kulia kiasi na hali.
class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.order, this.selected = false});
  final Order order;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = order;
    final t = Tone.of(context);
    final worker = o.assignedTo == null ? null : ref.watch(profilesProvider).value?[o.assignedTo!];
    final label = TextStyle(color: t.faint, fontSize: 12, letterSpacing: 0.3);
    const strong = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.6);
    final to = o.deliveryType == DeliveryType.mkoani
        ? (o.region?.isNotEmpty == true ? o.region! : o.destination)
        : (o.address.isNotEmpty ? o.address : '-');

    Widget place(String caption, String value, {bool upper = true}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(caption, style: label),
        const SizedBox(height: 3),
        Text(
          upper ? value.toUpperCase() : value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: upper ? strong : strong.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0, fontSize: 14.5),
        ),
      ],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? t.marker : (t.cardShadow.isEmpty ? t.line : Colors.transparent),
          width: selected ? 1.6 : 1,
        ),
        boxShadow: t.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.go('/orders/${o.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: place('Mteja', o.customerName, upper: false)),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 4, 8, 0),
                            child: Icon(
                              o.deliveryType == DeliveryType.mkoani
                                  ? Icons.directions_bus_outlined
                                  : Icons.two_wheeler_outlined,
                              color: t.pen,
                              size: 24,
                            ),
                          ),
                          Expanded(flex: 5, child: place('Kwenda', to)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ['#${o.id}', o.items, if (worker != null) worker.displayName].join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tabularSans.copyWith(color: t.muted, fontSize: 13.5, letterSpacing: 0.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(tsh(o.amount), style: tabularSans.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    // Hali inaruka hadi ukurasa wa order (view transition).
                    Hero(tag: 'order-status-${o.id}', child: StatusChip(o.status, size: 11.5)),
                    if (o.smsStatus == SmsStatus.failed) ...[const SizedBox(height: 6), SmsChip(o.smsStatus!)],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
