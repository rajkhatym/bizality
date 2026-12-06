import 'package:flutter/material.dart';

import '../../models/order.dart';

/// Rangi ya kila hali: bluu = mpya, dhahabu = inashughulikiwa, kijani = imekamilika.
Color stampColor(OrderStatus s, bool dark) => switch (s) {
  OrderStatus.newOrder => dark ? const Color(0xFF8EA6FF) : const Color(0xFF3B4FD8),
  OrderStatus.accepted => dark ? const Color(0xFFF7B544) : const Color(0xFFE59A0C),
  OrderStatus.onTheWay => dark ? const Color(0xFFFFA45C) : const Color(0xFFE5730C),
  OrderStatus.delivered => dark ? const Color(0xFF5FD37A) : const Color(0xFF22A93B),
  OrderStatus.shipped => dark ? const Color(0xFF5FD37A) : const Color(0xFF22A93B),
  OrderStatus.cancelled => dark ? const Color(0xFFA6A7BF) : const Color(0xFF9A9AAB),
};

/// Hali ya order: kitone cha rangi na neno kwa herufi kubwa (MPYA, IMEFIKA...).
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.size = 12.5});
  final OrderStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = stampColor(status, dark);
    // Hali ikibadilika, rangi na neno vinahama kwa uhuishaji unaoweza kukatizwa.
    return Material(
      type: MaterialType.transparency, // ili Hero ifanye kazi bila kubadili mtindo wa maandishi
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: size * 0.8,
              height: size * 0.8,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            SizedBox(width: size * 0.45),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                status.label.toUpperCase(),
                key: ValueKey(status),
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: c,
                  fontSize: size,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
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
