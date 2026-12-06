import 'package:bizality_v2/features/chat/channel_status.dart';
import 'package:bizality_v2/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 6, 12);

Order o(DeliveryType type, OrderStatus status, {SmsStatus? sms, int agoMin = 5, DateTime? updated}) => Order(
  id: 1,
  customerName: 'Mteja',
  customerPhone: '0712000000',
  items: 'Kitu',
  amount: 1000,
  deliveryType: type,
  address: 'Sinza',
  notes: '',
  status: status,
  createdBy: 'u1',
  smsStatus: sms,
  createdAt: now.subtract(Duration(minutes: agoMin)),
  updatedAt: updated ?? now,
);

List<String>? s(String name, List<Order> list) => channelStatus(name, list, now)?.map((p) => '$p').toList();

void main() {
  test('aina ya channel kutoka kwenye jina', () {
    expect(channelKind('delivery'), ChannelKind.mjini);
    expect(channelKind('Mikoani'), ChannelKind.mkoani);
    expect(channelKind('general'), ChannelKind.general);
    expect(channelKind('mauzo'), isNull);
    expect(channelStatus('mauzo', const [], now), isNull);
  });

  test('delivery: zinasubiri, njiani, umoja na wingi; mikoani haihesabiwi', () {
    final list = [
      o(DeliveryType.mjini, OrderStatus.newOrder),
      o(DeliveryType.mjini, OrderStatus.newOrder),
      o(DeliveryType.mjini, OrderStatus.onTheWay),
      o(DeliveryType.mkoani, OrderStatus.newOrder),
    ];
    expect(s('delivery', list), ['2 zinasubiri', '1 iko njiani']);
    expect(s('delivery', const []), ['Hakuna delivery inayosubiri']);
  });

  test('order iliyokaa dakika 30+ na SMS iliyoshindwa ni tahadhari nyekundu', () {
    final list = [
      o(DeliveryType.mjini, OrderStatus.newOrder, agoMin: 45),
      o(DeliveryType.mjini, OrderStatus.delivered, sms: SmsStatus.failed),
    ];
    expect(s('delivery', list), ['!SMS 1 imeshindwa', '!1 haijachukuliwa kwa dakika 30+', '1 inasubiri']);
  });

  test('mikoani: zinasubiri kutumwa na zilizotumwa leo', () {
    final list = [
      o(DeliveryType.mkoani, OrderStatus.newOrder),
      o(DeliveryType.mkoani, OrderStatus.accepted),
      o(DeliveryType.mkoani, OrderStatus.shipped),
      o(DeliveryType.mkoani, OrderStatus.shipped, updated: now.subtract(const Duration(days: 2))),
    ];
    expect(s('mikoani', list), ['2 zinasubiri kutumwa', '1 imetumwa leo']);
    expect(s('mikoani', const []), ['Mizigo yote imetumwa']);
  });

  test('general: orders za leo na zilizokamilika, bila zilizositishwa', () {
    final list = [
      o(DeliveryType.mjini, OrderStatus.newOrder),
      o(DeliveryType.mkoani, OrderStatus.shipped),
      o(DeliveryType.mjini, OrderStatus.delivered),
      o(DeliveryType.mjini, OrderStatus.cancelled),
    ];
    expect(s('general', list), ['Orders 3 leo', '2 zimekamilika']);
  });

  test('anaandika', () {
    expect(typingLabel(const []), isNull);
    expect(typingLabel(['Asha']), 'Asha anaandika…');
    expect(typingLabel(['Asha', 'Juma']), 'Asha na Juma wanaandika…');
    expect(typingLabel(['A', 'B', 'C']), 'Watu 3 wanaandika…');
  });
}
