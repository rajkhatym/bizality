import 'package:flutter/material.dart';

/// Upana ambapo orodha na maelezo vinakaa pamoja (kama Slack/Linear).
const splitBreakpoint = 1000.0;

/// Inaambia ukurasa kama uko ndani ya kidirisha cha kulia cha [SplitView].
class SplitScope extends InheritedWidget {
  const SplitScope({super.key, required this.split, required super.child});
  final bool split;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SplitScope>()?.split ?? false;

  @override
  bool updateShouldNotify(SplitScope old) => old.split != split;
}

/// Skrini pana: orodha kushoto, ukurasa uliochaguliwa kulia.
/// Simu: [detail] peke yake (navigator ya kawaida, orodha ikiwa ukurasa wa kwanza).
class SplitView extends StatelessWidget {
  const SplitView({super.key, required this.list, required this.detail, this.listWidth = 380});

  final Widget list;
  final Widget detail;
  final double listWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= splitBreakpoint;
    if (!wide) return PanelIfWide(child: SplitScope(split: false, child: detail));
    // Paneli mbili zenye kona za mviringo, zikiwa na nafasi ndogo katikati.
    return Row(
      children: [
        SizedBox(
          width: listWidth,
          child: Panel(child: list),
        ),
        const SizedBox(width: 8),
        // Hero za orodha hazirukii kidirisha cha kulia.
        Expanded(
          child: Panel(
            child: HeroMode(enabled: false, child: SplitScope(split: true, child: detail)),
          ),
        ),
      ],
    );
  }
}

/// Kidirisha cha kulia kikiwa hakuna kilichochaguliwa.
class EmptyPane extends StatelessWidget {
  const EmptyPane({super.key, required this.icon, required this.title, required this.hint});
  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: scheme.outline),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(hint, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Namba ya kitu kilichochaguliwa kutoka kwenye njia, mfano /chat/5 -> 5.
int? selectedIdFrom(Uri uri) {
  final s = uri.pathSegments;
  return s.length >= 2 ? int.tryParse(s[1]) : null;
}

/// Paneli: kadi nyeupe yenye kona za mviringo laini (superellipse) na mstari hafifu,
/// inayoelea juu ya mandhari ya pembeni kwenye skrini pana.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  static const radius = 16.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: scheme.outlineVariant),
    );
    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(radius))),
        shadows: [BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 2))],
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ShapeDecoration(shape: shape),
          child: child,
        ),
      ),
    );
  }
}

/// Ukurasa usio na orodha (mfano Timu): paneli moja kwenye skrini pana.
class PanelIfWide extends StatelessWidget {
  const PanelIfWide({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width >= 800 ? Panel(child: child) : child;
}
