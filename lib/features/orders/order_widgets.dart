import 'package:flutter/material.dart';

import '../../core/ux.dart';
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
    // Hali ikibadilika, rangi na maandishi vinahama kwa uhuishaji unaoweza
    // kukatizwa (implicit animation): bonyeza tena katikati, unaanza kutoka
    // pale ulipofika, hauruki.
    return Material(
      type: MaterialType.transparency, // ili Hero ifanye kazi bila kubadili mtindo wa maandishi
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: smoothBox(color: c.withValues(alpha: dark ? 0.25 : 0.15), radius: BorderRadius.circular(10)),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(status.label,
                key: ValueKey(status),
                style: TextStyle(color: dark ? c.shade200 : c.shade800, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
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
      Text(status.label, style: TextStyle(color: color, fontSize: 12)),
    ]);
  }
}
