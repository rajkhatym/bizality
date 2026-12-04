import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';

/// Kiunzi cha app: NavigationBar kwenye simu, NavigationRail kwenye skrini pana (web).
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider);
    final orders = ref.watch(ordersProvider).value ?? const <Order>[];
    // Badge: orders mpya ambazo mtumiaji huyu anaweza kuchukua.
    final waiting = me == null
        ? 0
        : orders.where((o) => o.actionsFor(me.role).contains(OrderAction.accept)).length;
    final waitingForAdmin = me?.role == Role.admin
        ? orders.where((o) => o.smsStatus == SmsStatus.failed).length
        : 0;
    final badge = waiting + waitingForAdmin;

    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

    Widget ordersIcon(IconData icon) =>
        badge > 0 ? Badge(label: Text('$badge'), child: Icon(icon)) : Icon(icon);

    final wide = MediaQuery.sizeOf(context).width >= 800;
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: go,
            labelType: NavigationRailLabelType.all,
            destinations: [
              const NavigationRailDestination(
                  icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: Text('Chat')),
              NavigationRailDestination(
                  icon: ordersIcon(Icons.local_shipping_outlined),
                  selectedIcon: ordersIcon(Icons.local_shipping),
                  label: const Text('Orders')),
              const NavigationRailDestination(
                  icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: Text('Timu')),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ]),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: go,
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'Chat'),
          NavigationDestination(
              icon: ordersIcon(Icons.local_shipping_outlined),
              selectedIcon: ordersIcon(Icons.local_shipping),
              label: 'Orders'),
          const NavigationDestination(
              icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Timu'),
        ],
      ),
    );
  }
}
