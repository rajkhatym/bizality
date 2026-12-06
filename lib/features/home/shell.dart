import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../../core/ux.dart';
import 'command_menu.dart';

/// Kiunzi cha app: NavigationBar kwenye simu, NavigationRail kwenye skrini pana (web).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// Shortcuts za kibodi kote kwenye app: ⌘K/Ctrl+K menyu ya amri,
  /// ⌘1/2/3 kubadili Chat/Orders/Timu.
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return false;
    final kb = HardwareKeyboard.instance;
    final mod = isApple ? kb.isMetaPressed : kb.isControlPressed;
    if (!mod) return false;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.keyK) {
      _openMenu();
      return true;
    }
    final tab = {LogicalKeyboardKey.digit1: 0, LogicalKeyboardKey.digit2: 1, LogicalKeyboardKey.digit3: 2}[k];
    if (tab != null) {
      widget.shell.goBranch(tab);
      return true;
    }
    return false;
  }

  Future<void> _openMenu() async {
    if (_menuOpen || !mounted) return;
    _menuOpen = true;
    await openCommandMenu(context);
    _menuOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    final me = ref.watch(myProfileProvider);
    final orders = ref.watch(visibleOrdersProvider).value ?? const <Order>[];
    // Badge: orders mpya ambazo mtumiaji huyu anaweza kuchukua.
    final waiting = me == null ? 0 : orders.where((o) => o.actionsFor(me.role).contains(OrderAction.accept)).length;
    final waitingForAdmin = me?.role == Role.admin ? orders.where((o) => o.smsStatus == SmsStatus.failed).length : 0;
    final badge = waiting + waitingForAdmin;

    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

    Widget ordersIcon(IconData icon) => badge > 0
        ? Badge(
            label: Text('$badge', style: tabular),
            child: Icon(icon),
          )
        : Icon(icon);

    final wide = MediaQuery.sizeOf(context).width >= 800;
    if (wide) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: go,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tooltip(
                  message: 'Tafuta (${shortcutLabel('K')})',
                  child: InkWell(
                    customBorder: smooth(12),
                    onTap: _openMenu,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Column(
                        children: [const Icon(Icons.search), const SizedBox(height: 4), KeyHint(shortcutLabel('K'))],
                      ),
                    ),
                  ),
                ),
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.forum_outlined),
                  selectedIcon: Icon(Icons.forum),
                  label: Text('Chat'),
                ),
                NavigationRailDestination(
                  icon: ordersIcon(Icons.local_shipping_outlined),
                  selectedIcon: ordersIcon(Icons.local_shipping),
                  label: const Text('Orders'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: Text('Timu'),
                ),
              ],
            ),
            // Kurasa zinakaa ndani ya paneli zenye kona za mviringo juu ya mandhari ya pembeni.
            Expanded(
              child: Padding(padding: const EdgeInsets.fromLTRB(0, 8, 8, 8), child: shell),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: go,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum),
              label: 'Chat',
            ),
            NavigationDestination(
              icon: ordersIcon(Icons.local_shipping_outlined),
              selectedIcon: ordersIcon(Icons.local_shipping),
              label: 'Orders',
            ),
            const NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Timu',
            ),
          ],
        ),
      ),
    );
  }
}
