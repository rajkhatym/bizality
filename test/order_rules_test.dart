import 'package:bizality_v2/models/chat.dart';
import 'package:bizality_v2/models/order.dart';
import 'package:bizality_v2/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

Order order({
  DeliveryType type = DeliveryType.mjini,
  OrderStatus status = OrderStatus.newOrder,
  SmsStatus? sms,
}) =>
    Order(
      id: 1,
      customerName: 'Mteja',
      customerPhone: '0712000000',
      items: 'Kitu',
      amount: 1000,
      deliveryType: type,
      region: type == DeliveryType.mkoani ? 'Mwanza' : null,
      address: 'Sinza',
      notes: '',
      status: status,
      createdBy: 'u1',
      smsStatus: sms,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  group('Order.actionsFor', () {
    test('delivery anachukua na kumaliza order ya mjini', () {
      expect(order().actionsFor(Role.delivery), [OrderAction.accept]);
      expect(order(status: OrderStatus.accepted).actionsFor(Role.delivery),
          [OrderAction.startDelivery, OrderAction.markDelivered]);
      expect(order(status: OrderStatus.onTheWay).actionsFor(Role.delivery), [OrderAction.markDelivered]);
      expect(order(status: OrderStatus.delivered).actionsFor(Role.delivery), isEmpty);
    });

    test('delivery hashughulikii mikoani, shipping hashughulikii mjini', () {
      expect(order(type: DeliveryType.mkoani).actionsFor(Role.delivery), isEmpty);
      expect(order().actionsFor(Role.shipping), isEmpty);
    });

    test('shipping anatuma mzigo wa mikoani na kurudia SMS iliyofeli', () {
      expect(order(type: DeliveryType.mkoani).actionsFor(Role.shipping), [OrderAction.accept, OrderAction.ship]);
      expect(
          order(type: DeliveryType.mkoani, status: OrderStatus.shipped, sms: SmsStatus.failed)
              .actionsFor(Role.shipping),
          [OrderAction.sendSms]);
      expect(
          order(type: DeliveryType.mkoani, status: OrderStatus.shipped, sms: SmsStatus.sent)
              .actionsFor(Role.shipping),
          isEmpty);
    });

    test('mfanyakazi wa kawaida anaona tu', () {
      expect(order().actionsFor(Role.staff), isEmpty);
      expect(order(type: DeliveryType.mkoani).actionsFor(Role.staff), isEmpty);
    });

    test('admin ana hatua zote pamoja na hariri na futa', () {
      expect(order().actionsFor(Role.admin), [OrderAction.accept, OrderAction.edit, OrderAction.cancel]);
      expect(order(status: OrderStatus.cancelled).actionsFor(Role.admin), isEmpty);
    });
  });

  test('Message.findOrderRef', () {
    expect(Message.findOrderRef('Angalia #104 tafadhali'), 104);
    expect(Message.findOrderRef('#7 imefika'), 7);
    expect(Message.findOrderRef('hakuna order hapa'), isNull);
    expect(Message.findOrderRef('rangi#fff'), isNull);
  });

  test('Order.destination', () {
    expect(order(type: DeliveryType.mkoani).destination, 'Mwanza, Sinza');
    expect(order().destination, 'Sinza');
  });
}
