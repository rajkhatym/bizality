import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:intl/intl.dart';

final _money = NumberFormat.decimalPattern('en');
final _time = DateFormat('HH:mm');
final _date = DateFormat('d MMM yyyy');
final _dateTime = DateFormat('d MMM, HH:mm');

String tsh(num amount) => 'TSh ${_money.format(amount)}';

final _compact = NumberFormat.compact(locale: 'en');

/// Kifupi kwa sehemu ndogo: TSh 1.03M
String tshShort(num amount) => 'TSh ${_compact.format(amount)}';

String timeOnly(DateTime d) => _time.format(d.toLocal());

String dateTime(DateTime d) => _dateTime.format(d.toLocal());

/// "Leo", "Jana" au tarehe kamili.
String dayLabel(DateTime d, {DateTime? now}) {
  final local = d.toLocal();
  final today = (now ?? DateTime.now());
  final a = DateTime(local.year, local.month, local.day);
  final b = DateTime(today.year, today.month, today.day);
  final diff = b.difference(a).inDays;
  if (diff == 0) return 'Leo';
  if (diff == 1) return 'Jana';
  return _date.format(local);
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// Herufi ya kwanza kubwa kwa kuonyesha: "general" -> "General".
String capFirst(String s) => s.isEmpty ? s : s.characters.first.toUpperCase() + s.characters.skip(1).string;
