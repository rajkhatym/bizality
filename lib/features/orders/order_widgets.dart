import 'package:flutter/material.dart';

import '../../models/order.dart';

/// Rangi za wino wa muhuri kwa kila hali.
Color stampColor(OrderStatus s, bool dark) => switch (s) {
  OrderStatus.newOrder => dark ? const Color(0xFF8FB4F0) : const Color(0xFF1F4E9C),
  OrderStatus.accepted => dark ? const Color(0xFFB3B6F2) : const Color(0xFF3B3F99),
  OrderStatus.onTheWay => dark ? const Color(0xFFF2A772) : const Color(0xFFB8501A),
  OrderStatus.delivered => dark ? const Color(0xFF8FD19B) : const Color(0xFF2F7A3D),
  OrderStatus.shipped => dark ? const Color(0xFF7FD0C9) : const Color(0xFF136B66),
  OrderStatus.cancelled => dark ? const Color(0xFFA69C8B) : const Color(0xFF7D7466),
};

/// Hali ya order kama muhuri wa wino: herufi kubwa za mono, mpaka wa rangi
/// ileile, na mzunguko mdogo kama muhuri uliopigwa kwa mkono.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final c = stampColor(status, Theme.of(context).brightness == Brightness.dark);
    // Hali ikibadilika, rangi na neno vinahama kwa uhuishaji unaoweza kukatizwa.
    return Material(
      type: MaterialType.transparency, // ili Hero ifanye kazi bila kubadili mtindo wa maandishi
      child: Transform.rotate(
        angle: -0.035,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: c.withValues(alpha: 0.9), width: 1.6),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                status.label.toUpperCase(),
                key: ValueKey(status),
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  color: c.withValues(alpha: 0.92),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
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
