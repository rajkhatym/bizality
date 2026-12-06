import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../../core/theme.dart';
import '../../core/ux.dart';
import 'command_menu.dart';

/// Kiunzi cha app: NavigationBar kwenye simu, NavigationRail kwenye skrini pana (web).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.shell, this.location = '/'});

  final StatefulNavigationShell shell;

  /// Njia ya sasa: kwenye simu menyu ya chini inafichwa ndani ya ukurasa wa maelezo.
  final String location;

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
    final tab = {
      LogicalKeyboardKey.digit1: 0,
      LogicalKeyboardKey.digit2: 1,
      LogicalKeyboardKey.digit3: 2,
      LogicalKeyboardKey.digit4: 3,
    }[k];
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
                const NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: Text('Mimi'),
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
    // Simu: vichupo vinne, kitufe cha duara cha navy katikati (tafuta).
    // Ndani ya order, mazungumzo au fomu: skrini nzima, kama app za iPhone.
    final inside = Uri.parse(widget.location).pathSegments.length > 1;
    return Scaffold(
      extendBody: true, // orodha zinapita nyuma ya kitufe cha katikati
      body: shell,
      bottomNavigationBar: inside
          ? null
          : _BottomBar(
              current: shell.currentIndex,
              onTap: (i) {
                Haptics.tap();
                go(i);
              },
              onCenter: () {
                Haptics.tap();
                _openMenu();
              },
              badge: badge,
            ),
    );
  }
}

/// Menyu ya chini: Chat, Orders | kitufe cha katikati | Timu, Mimi.
/// Kilichochaguliwa kina neno la dhahabu.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.current, required this.onTap, required this.onCenter, required this.badge});
  final int current;
  final ValueChanged<int> onTap;
  final VoidCallback onCenter;
  final int badge;

  static const _items = [
    (Icons.forum_outlined, 'Chat'),
    (Icons.local_shipping_outlined, 'Orders'),
    (Icons.groups_outlined, 'Timu'),
    (Icons.person_outline_rounded, 'Mimi'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    const barHeight = 68.0;
    const lift = 26.0; // kiasi kitufe cha katikati kinachopanda juu ya menyu

    Widget item(int i) {
      final (icon, label) = _items[i];
      final selected = i == current;
      Widget ic = Icon(icon, size: 26, color: t.ink);
      if (i == 1 && badge > 0) {
        ic = Badge(
          label: Text('$badge', style: tabular),
          child: ic,
        );
      }
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: () => onTap(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ic,
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 150),
                  style: TextStyle(
                    fontFamily: sans,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? t.marker : t.ink,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: barHeight + bottom + lift,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight + bottom,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.card,
                boxShadow: const [BoxShadow(color: Color(0x141D1D2B), blurRadius: 16, offset: Offset(0, -4))],
                border: t.cardShadow.isEmpty ? Border(top: BorderSide(color: t.line)) : null,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottom),
                child: Row(children: [item(0), item(1), const SizedBox(width: 84), item(2), item(3)]),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Tooltip(
                message: 'Tafuta',
                child: Semantics(
                  button: true,
                  label: 'Tafuta',
                  child: GestureDetector(
                    onTap: onCenter,
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: const BoxDecoration(
                        color: Tone.navy,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color(0x4023206E), blurRadius: 14, offset: Offset(0, 6))],
                      ),
                      child: const CustomPaint(
                        painter: _ScanCorners(),
                        child: Icon(Icons.search_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pembe nne za "scan" kuzunguka ikoni ya kutafuta.
class _ScanCorners extends CustomPainter {
  const _ScanCorners();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final r = Rect.fromCenter(center: size.center(Offset.zero), width: 32, height: 32);
    const l = 9.0;
    const c = 4.0;
    for (final (o, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(o.dx, o.dy + dy * l)
          ..lineTo(o.dx, o.dy + dy * c)
          ..quadraticBezierTo(o.dx, o.dy, o.dx + dx * c, o.dy)
          ..lineTo(o.dx + dx * l, o.dy),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_ScanCorners old) => false;
}
