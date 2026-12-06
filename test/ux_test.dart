import 'package:bizality_v2/core/ux.dart';
import 'package:bizality_v2/models/order.dart';
import 'package:bizality_v2/models/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'order_rules_test.dart' show order;

void main() {
  test('newClientId ni UUID v4 tofauti kila mara', () {
    final re = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final ids = {for (var i = 0; i < 500; i++) newClientId()};
    expect(ids.length, 500);
    expect(ids.every(re.hasMatch), isTrue);
  });

  test('withStatus inabadili hali tu (optimistic)', () {
    final o = order().withStatus(OrderStatus.accepted, assignedTo: 'u2');
    expect(o.status, OrderStatus.accepted);
    expect(o.assignedTo, 'u2');
    expect(o.customerName, 'Mteja');
  });

  test('SMS inayotumwa sasa hivi haiwezi kutumwa tena (double charge)', () {
    final o = order(type: DeliveryType.mkoani, status: OrderStatus.shipped, sms: SmsStatus.sending);
    expect(o.actionsFor(Role.admin), isNot(contains(OrderAction.sendSms)));
  });

  testWidgets('undoable: Tendua inazuia kitendo', (tester) async {
    var committed = false, undone = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () =>
                  undoable(c, message: 'Imefutwa', commit: () async => committed = true, onUndo: () => undone = true),
              child: const Text('futa'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('futa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tendua'));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
    expect(committed, isFalse);
  });

  testWidgets('undoable: bila Tendua, kitendo kinafanyika', (tester) async {
    var committed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () => undoable(c, message: 'Imefutwa', commit: () async => committed = true),
              child: const Text('futa'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('futa'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // snackbar inaingia
    await tester.pump(const Duration(seconds: 6)); // muda wa kutendua unaisha
    await tester.pumpAndSettle();
    expect(committed, isTrue);
  });

  testWidgets('BalancedText inapunguza upana ili mstari wa mwisho usibaki na neno moja', (tester) async {
    const text = 'Hakuna order inayoendelea kwa sasa hivi leo';
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(width: 300, child: BalancedText(text, style: TextStyle(fontSize: 20))),
        ),
      ),
    );
    final box = tester.getSize(find.byType(Text));
    expect(box.width, lessThan(300));
  });
}
