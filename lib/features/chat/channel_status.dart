import '../../models/order.dart';

/// Kipande kimoja cha mstari wa hali chini ya jina la channel.
class StatusPart {
  const StatusPart(this.text, {this.alert = false});
  final String text;

  /// Kinahitaji hatua (SMS imeshindwa, order imekaa bila kuchukuliwa): rangi nyekundu.
  final bool alert;

  @override
  bool operator ==(Object other) => other is StatusPart && other.text == text && other.alert == alert;
  @override
  int get hashCode => Object.hash(text, alert);
  @override
  String toString() => alert ? '!$text' : text;
}

enum ChannelKind { mjini, mkoani, general }

/// Aina ya channel kutokana na jina lake; null = channel isiyohusu orders.
ChannelKind? channelKind(String name) {
  final n = name.toLowerCase();
  if (n.contains('delivery') || n.contains('mjini')) return ChannelKind.mjini;
  if (n.contains('mikoani') || n.contains('mkoani') || n.contains('shipping')) return ChannelKind.mkoani;
  if (n.contains('general') || n.contains('ofisi') || n.contains('wote')) return ChannelKind.general;
  return null;
}

/// Order mpya ikikaa muda huu bila kuchukuliwa, inaonyeshwa kwa rangi nyekundu.
const staleAfter = Duration(minutes: 30);

/// Hali ya sasa ya kazi kwa channel. Null = tumia maelezo ya kawaida ya channel.
List<StatusPart>? channelStatus(String name, List<Order> orders, DateTime now) {
  final kind = channelKind(name);
  if (kind == null) return null;
  bool today(DateTime d) {
    final l = d.toLocal();
    return l.year == now.year && l.month == now.month && l.day == now.day;
  }

  final mine = switch (kind) {
    ChannelKind.mjini => orders.where((o) => o.deliveryType == DeliveryType.mjini),
    ChannelKind.mkoani => orders.where((o) => o.deliveryType == DeliveryType.mkoani),
    ChannelKind.general => orders,
  }.toList();
  final stale = mine.where((o) => o.status == OrderStatus.newOrder && now.difference(o.createdAt) >= staleAfter).length;
  final smsFailed = mine.where((o) => o.smsStatus == SmsStatus.failed).length;
  String n(int c, String one, String many) => '$c ${c == 1 ? one : many}';

  final parts = <StatusPart>[];
  switch (kind) {
    case ChannelKind.mjini:
      final waiting = mine.where((o) => o.status == OrderStatus.newOrder).length;
      final onWay = mine.where((o) => o.status == OrderStatus.onTheWay).length;
      final taken = mine.where((o) => o.status == OrderStatus.accepted).length;
      if (waiting > 0) parts.add(StatusPart(n(waiting, 'inasubiri', 'zinasubiri')));
      if (taken > 0) parts.add(StatusPart(n(taken, 'imechukuliwa', 'zimechukuliwa')));
      if (onWay > 0) parts.add(StatusPart(n(onWay, 'iko njiani', 'ziko njiani')));
      if (parts.isEmpty) parts.add(const StatusPart('Hakuna delivery inayosubiri'));
    case ChannelKind.mkoani:
      final toShip = mine.where((o) => o.status == OrderStatus.newOrder || o.status == OrderStatus.accepted).length;
      final shippedToday = mine.where((o) => o.status == OrderStatus.shipped && today(o.updatedAt)).length;
      if (toShip > 0) parts.add(StatusPart(n(toShip, 'inasubiri kutumwa', 'zinasubiri kutumwa')));
      if (shippedToday > 0) parts.add(StatusPart('${n(shippedToday, 'imetumwa', 'zimetumwa')} leo'));
      if (parts.isEmpty) parts.add(const StatusPart('Mizigo yote imetumwa'));
    case ChannelKind.general:
      final todays = mine.where((o) => today(o.createdAt) && o.status != OrderStatus.cancelled).length;
      final done = mine
          .where((o) => (o.status == OrderStatus.delivered || o.status == OrderStatus.shipped) && today(o.updatedAt))
          .length;
      parts.add(StatusPart('Orders $todays leo'));
      if (done > 0) parts.add(StatusPart(n(done, 'imekamilika', 'zimekamilika')));
  }
  // Tahadhari kwanza: zisikatwe mstari ukiwa mrefu kwenye simu.
  final alerts = [
    if (smsFailed > 0) StatusPart(smsFailed == 1 ? 'SMS 1 imeshindwa' : 'SMS $smsFailed zimeshindwa', alert: true),
    if (stale > 0) StatusPart('${n(stale, 'haijachukuliwa', 'hazijachukuliwa')} kwa dakika 30+', alert: true),
  ];
  return [...alerts, ...parts];
}

/// "Asha anaandika…", "Asha na Juma wanaandika…", "Watu 3 wanaandika…".
String? typingLabel(List<String> names) {
  if (names.isEmpty) return null;
  if (names.length == 1) return '${names.first} anaandika…';
  if (names.length == 2) return '${names[0]} na ${names[1]} wanaandika…';
  return 'Watu ${names.length} wanaandika…';
}
