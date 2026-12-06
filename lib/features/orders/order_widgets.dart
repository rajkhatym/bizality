import 'package:flutter/material.dart';

import '../../models/order.dart';

/// Rangi ya tag kwa kila hali (kama "select" za Notion).
Color stampColor(OrderStatus s, bool dark) => switch (s) {
  OrderStatus.newOrder => dark ? const Color(0xFF8DB6EC) : const Color(0xFF2B5C9E),
  OrderStatus.accepted => dark ? const Color(0xFFB9B2EE) : const Color(0xFF5A4BA6),
  OrderStatus.onTheWay => dark ? const Color(0xFFEDB27C) : const Color(0xFFA2561C),
  OrderStatus.delivered => dark ? const Color(0xFF8FCB9A) : const Color(0xFF3A7348),
  OrderStatus.shipped => dark ? const Color(0xFF83C9C2) : const Color(0xFF2A6F69),
  OrderStatus.cancelled => dark ? const Color(0xFFA5A29B) : const Color(0xFF7A7770),
};

/// Hali ya order kama tag tulivu: rangi hafifu nyuma, neno la rangi ileile.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = stampColor(status, dark);
    // Hali ikibadilika, rangi na neno vinahama kwa uhuishaji unaoweza kukatizwa.
    return Material(
      type: MaterialType.transparency, // ili Hero ifanye kazi bila kubadili mtindo wa maandishi
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: c.withValues(alpha: dark ? 0.18 : 0.11),
          borderRadius: BorderRadius.circular(4),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              status.label,
              key: ValueKey(status),
              style: TextStyle(fontFamily: 'Inter', color: c, fontSize: 12.5, fontWeight: FontWeight.w500),
            ),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          status.label,
          style: TextStyle(
            color: status == SmsStatus.failed ? color : Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
