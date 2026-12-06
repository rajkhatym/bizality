import 'package:flutter/material.dart';

import '../../models/order.dart';

MaterialColor statusColor(OrderStatus s) => switch (s) {
      OrderStatus.newOrder => Colors.blue,
      OrderStatus.accepted => Colors.indigo,
      OrderStatus.onTheWay => Colors.orange,
      OrderStatus.delivered => Colors.green,
      OrderStatus.shipped => Colors.teal,
      OrderStatus.cancelled => Colors.grey,
    };

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Minimalist: kidoti cha rangi + neno, bila kijaza. Hali ikibadilika,
    // rangi na neno vinahama kwa uhuishaji unaoweza kukatizwa katikati.
    final color = dark ? c.shade300 : c.shade600;
    return Material(
      type: MaterialType.transparency, // ili Hero ifanye kazi bila kubadili mtindo wa maandishi
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(status.label,
                key: ValueKey(status),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface, fontSize: 12.5, fontWeight: FontWeight.w500)),
          ),
        ),
      ]),
    );
  }
}

class SmsChip extends StatelessWidget {
  const SmsChip(this.status, {super.key});
  final SmsStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status) {
      SmsStatus.sent => (Icons.mark_chat_read, Colors.green),
      SmsStatus.pending || SmsStatus.sending => (Icons.schedule, Colors.orange),
      SmsStatus.failed => (Icons.sms_failed, Colors.red),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 4),
      Text(status.label,
          style: TextStyle(
              color: status == SmsStatus.failed ? color : Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12)),
    ]);
  }
}
