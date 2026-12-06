import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../orders/order_widgets.dart';

/// Kwenye Mac/iPhone ufunguo ni ⌘, kwingine Ctrl.
bool get isApple => defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;

/// Kibodi halisi ipo (web/desktop): hapo tunaonyesha vidokezo vya shortcuts.
bool get hasHardwareKeyboard =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.linux;

String shortcutLabel(String key) => isApple ? 'Cmd+$key' : 'Ctrl+$key';

/// Kidokezo kidogo cha shortcut (kama "⌘K").
class KeyHint extends StatelessWidget {
  const KeyHint(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Kama kitufe halisi cha kibodi: mpaka wa wino na kivuli kigumu kidogo.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(label, style: tabular.copyWith(fontSize: 11, color: scheme.onSurfaceVariant)),
    );
  }
}

class _Item {
  const _Item(this.icon, this.title, this.subtitle, this.path, {this.hint, this.trailing});
  final IconData icon;
  final String title;
  final String subtitle;
  final String path;
  final String? hint;
  final Widget? trailing;
}

/// Fungua menyu ya amri (⌘K / Ctrl+K): tafuta channel, order (#namba au jina
/// la mteja), au nenda ukurasa wowote kwa kibodi tu.
Future<void> openCommandMenu(BuildContext context) {
  final router = GoRouter.of(context);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => _CommandMenu(onGo: router.go),
  );
}

class _CommandMenu extends ConsumerStatefulWidget {
  const _CommandMenu({required this.onGo});
  final void Function(String) onGo;

  @override
  ConsumerState<_CommandMenu> createState() => _CommandMenuState();
}

class _CommandMenuState extends ConsumerState<_CommandMenu> {
  final _q = TextEditingController();
  final _scroll = ScrollController();
  int _sel = 0;

  @override
  void dispose() {
    _q.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_Item> _items() {
    final q = _q.text.trim().toLowerCase().replaceFirst('#', '');
    final me = ref.read(myProfileProvider);
    final pages = <_Item>[
      _Item(Icons.forum_outlined, 'Chat', 'Kurasa', '/chat', hint: shortcutLabel('1')),
      _Item(Icons.local_shipping_outlined, 'Orders', 'Kurasa', '/orders', hint: shortcutLabel('2')),
      _Item(Icons.groups_outlined, 'Timu', 'Kurasa', '/team', hint: shortcutLabel('3')),
      if (me?.isAdmin == true) const _Item(Icons.add_circle_outline, 'Order mpya', 'Kitendo', '/orders/new'),
    ];
    final channels = [
      for (final c in ref.read(channelsProvider).value ?? const [])
        _Item(
          Icons.forum_outlined,
          capFirst(c.name),
          c.description.isEmpty ? 'Channel' : c.description,
          '/chat/${c.id}',
        ),
    ];
    final orders = [
      for (final o in ref.read(visibleOrdersProvider).value ?? const [])
        _Item(
          Icons.receipt_long_outlined,
          '#${o.id}  ${o.customerName}',
          '${o.destination} · ${tsh(o.amount)}',
          '/orders/${o.id}',
          trailing: StatusChip(o.status),
        ),
    ];
    bool match(_Item i) => q.isEmpty || '${i.title} ${i.subtitle}'.toLowerCase().contains(q);
    return [
      ...pages.where(match),
      ...channels.where(match),
      ...(q.isEmpty ? orders.take(6) : orders.where(match).take(30)),
    ];
  }

  void _open(_Item i) {
    Navigator.pop(context);
    widget.onGo(i.path);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e, List<_Item> items) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _sel = (_sel + 1).clamp(0, items.length - 1));
    } else if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _sel = (_sel - 1).clamp(0, items.length - 1));
    } else if (e.logicalKey == LogicalKeyboardKey.enter && items.isNotEmpty) {
      _open(items[_sel.clamp(0, items.length - 1)]);
    } else {
      return KeyEventResult.ignored;
    }
    // Weka kilichochaguliwa kionekane.
    if (_scroll.hasClients) {
      const rowH = 56.0;
      final top = _sel * rowH, view = _scroll.position.viewportDimension;
      if (top < _scroll.offset) _scroll.jumpTo(top);
      if (top + rowH > _scroll.offset + view) _scroll.jumpTo(top + rowH - view);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    return Align(
      alignment: const Alignment(0, -0.6),
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 12, left: 12, right: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Color(0x29000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Material(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            color: theme.colorScheme.surfaceContainerHigh,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 560, maxHeight: size.height * 0.6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Focus(
                    onKeyEvent: (n, e) => _onKey(n, e, items),
                    child: TextField(
                      controller: _q,
                      autofocus: true,
                      onChanged: (_) => setState(() => _sel = 0),
                      decoration: const InputDecoration(
                        hintText: 'Tafuta order, mteja, channel au ukurasa',
                        prefixIcon: Icon(Icons.search),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: items.isEmpty
                        ? const Padding(padding: EdgeInsets.all(24), child: Text('Hakuna kinacholingana'))
                        : ListView.builder(
                            controller: _scroll,
                            shrinkWrap: true,
                            itemExtent: 56,
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final it = items[i];
                              return ListTile(
                                selected: i == _sel,
                                selectedTileColor: theme.colorScheme.primaryContainer,
                                leading: Icon(it.icon),
                                title: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tabular),
                                subtitle: Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                                trailing:
                                    it.trailing ?? (it.hint != null && hasHardwareKeyboard ? KeyHint(it.hint!) : null),
                                onTap: () => _open(it),
                              );
                            },
                          ),
                  ),
                  if (hasHardwareKeyboard) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Row(
                        children: [
                          const KeyHint('↑↓'),
                          const SizedBox(width: 6),
                          Text('chagua', style: theme.textTheme.bodySmall),
                          const SizedBox(width: 14),
                          const KeyHint('Enter'),
                          const SizedBox(width: 6),
                          Text('fungua', style: theme.textTheme.bodySmall),
                          const SizedBox(width: 14),
                          const KeyHint('Esc'),
                          const SizedBox(width: 6),
                          Text('funga', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
