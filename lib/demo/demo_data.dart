// Data ya mfano kwa hali ya demo: flutter run --dart-define=DEMO=true
// Haitumii Supabase; inaonyesha jinsi app inavyoonekana.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart';

import '../data/providers.dart';
import '../models/chat.dart';
import '../models/order.dart';
import '../models/profile.dart';

const demoMode = bool.fromEnvironment('DEMO');

final _now = DateTime.now();
DateTime _ago(int minutes) => _now.subtract(Duration(minutes: minutes));

const _people = [
  Profile(id: 'u1', fullName: 'Rajab Salum', phone: '0712000001', role: Role.admin),
  Profile(id: 'u2', fullName: 'Juma Mussa', phone: '0712000002', role: Role.delivery),
  Profile(id: 'u3', fullName: 'Asha Bakari', phone: '0712000003', role: Role.shipping),
  Profile(id: 'u4', fullName: 'Neema John', phone: '0712000004', role: Role.staff),
  Profile(id: 'u5', fullName: 'Hamisi Ally', phone: '0712000005', role: Role.delivery),
];

Role get _demoRole => Role.parse(const String.fromEnvironment('DEMO_ROLE', defaultValue: 'admin'));

Profile get demoMe => _people.firstWhere((p) => p.role == _demoRole);

final _channels = [
  const Channel(id: 1, name: 'general', description: 'Mazungumzo ya ofisi nzima'),
  const Channel(id: 2, name: 'delivery', description: 'Delivery za mjini'),
  const Channel(id: 3, name: 'mikoani', description: 'Mizigo ya mikoani'),
];

Message _m(int id, String user, String body, int ago, {int? order, String? img, int channel = 1}) => Message(
  id: id,
  channelId: channel,
  userId: user,
  body: body,
  orderId: order ?? Message.findOrderRef(body),
  attachmentPath: img,
  thumb: img == null ? null : _risitiThumb,
  createdAt: _ago(ago),
);

final _messages = [
  _m(1, 'u1', 'Habari timu! Leo tuna orders 7, tujitahidi zote ziondoke kabla ya saa 10.', 1500),
  _m(2, 'u4', 'Sawa boss 👍', 1495),
  _m(3, 'u1', 'Mteja wa #104 amepiga simu, anataka mzigo ufike kabla ya saa 8 mchana.', 95),
  _m(4, 'u2', 'Nimeichukua, niko njiani kuelekea Sinza.', 90),
  _m(5, 'u2', 'Foleni kidogo Morocco lakini nitafika.', 89),
  _m(
    6,
    'u3',
    'Mzigo wa Mwanza #106 umepakiwa kwenye basi la Shabiby, risiti nimeambatisha na mteja ameshapata SMS ✅',
    40,
    img: 'u3/risiti.png',
  ),
  _m(7, 'u1', 'Kazi nzuri Asha! 🎉', 38),
  _m(8, 'u5', 'Order mpya #107 ya Mbezi naichukua baada ya hii.', 5),
  _m(9, 'u2', 'Pikipiki imejaa mafuta, tayari kwa safari za mchana.', 180, channel: 2),
  _m(10, 'u5', 'Nimefika Mbezi, namsubiri mteja ashuke.', 12, channel: 2),
  _m(11, 'u3', 'Basi la Dodoma linaondoka saa 1 asubuhi kesho.', 220, channel: 3),
  _m(12, 'u3', 'Mizigo 3 ya Mwanza imepakiwa, risiti zimeshatumwa.', 35, channel: 3),
];

Order _o(
  int id,
  String name,
  String phone,
  String items,
  double amount,
  DeliveryType t,
  String place,
  OrderStatus s,
  int ago, {
  String? region,
  String? worker,
  String? transporter,
  String? tracking,
  SmsStatus? sms,
  String? smsError,
}) => Order(
  id: id,
  customerName: name,
  customerPhone: phone,
  items: items,
  amount: amount,
  deliveryType: t,
  region: region,
  address: place,
  notes: '',
  status: s,
  assignedTo: worker,
  createdBy: 'u1',
  transporter: transporter,
  trackingNo: tracking,
  receiptPath: s == OrderStatus.shipped ? '$id/risiti.png' : null,
  receiptThumb: s == OrderStatus.shipped ? _risitiThumb : null,
  smsStatus: sms,
  smsError: smsError,
  createdAt: _ago(ago),
  updatedAt: _ago(ago ~/ 2),
);

final _orders = [
  _o(
    108,
    'Zawadi Mrema',
    '0754111222',
    'Gauni 2, Kiatu 1 (size 38)',
    85000,
    DeliveryType.mkoani,
    'Stendi ya Nyegezi',
    OrderStatus.newOrder,
    3,
    region: 'Mwanza',
  ),
  _o(
    107,
    'Baraka Kimaro',
    '0715333444',
    'Simu Tecno Spark 20',
    320000,
    DeliveryType.mjini,
    'Mbezi Beach, karibu na Shoppers',
    OrderStatus.newOrder,
    8,
  ),
  _o(
    105,
    'Halima Said',
    '0688555666',
    'Mafuta ya nywele x6',
    48000,
    DeliveryType.mkoani,
    'Ofisi za Dar Express',
    OrderStatus.accepted,
    70,
    region: 'Arusha',
    worker: 'u3',
  ),
  _o(
    104,
    'Grace Mushi',
    '0767777888',
    'Mkoba wa ngozi, Saa ya mkono',
    135000,
    DeliveryType.mjini,
    'Sinza Mori, nyumba ya bluu',
    OrderStatus.onTheWay,
    100,
    worker: 'u2',
  ),
  _o(
    106,
    'Peter Lyimo',
    '0713999000',
    'Viatu 3 (size 42, 43, 44)',
    210000,
    DeliveryType.mkoani,
    'Buzuruga stendi',
    OrderStatus.shipped,
    130,
    region: 'Mwanza',
    worker: 'u3',
    transporter: 'Shabiby',
    tracking: 'SHB-55821',
    sms: SmsStatus.sent,
  ),
  _o(
    103,
    'Mwanaidi Omari',
    '0622123456',
    'Pazia seti 2',
    95000,
    DeliveryType.mkoani,
    'Stendi kuu',
    OrderStatus.shipped,
    300,
    region: 'Dodoma',
    worker: 'u3',
    transporter: 'Kilimanjaro Express',
    tracking: 'KE-1189',
    sms: SmsStatus.failed,
    smsError: 'Africa\'s Talking: InsufficientBalance',
  ),
  _o(
    102,
    'Daudi Swai',
    '0784246810',
    'Blender Philips',
    140000,
    DeliveryType.mjini,
    'Kariakoo, Mtaa wa Congo',
    OrderStatus.delivered,
    400,
    worker: 'u5',
  ),
];

List<OrderEvent> _events(int orderId) {
  final o = _orders.firstWhere((x) => x.id == orderId);
  final base = o.createdAt;
  final list = [OrderEvent(id: 1, userId: 'u1', kind: 'created', note: 'Order imepostiwa', createdAt: base)];
  if (o.status != OrderStatus.newOrder) {
    list.add(
      OrderEvent(
        id: 2,
        userId: o.assignedTo,
        kind: 'accepted',
        note: 'Order imechukuliwa',
        createdAt: base.add(const Duration(minutes: 6)),
      ),
    );
  }
  if (o.status == OrderStatus.onTheWay || o.status == OrderStatus.delivered) {
    list.add(
      OrderEvent(
        id: 3,
        userId: o.assignedTo,
        kind: 'on_the_way',
        note: 'Mzigo uko njiani',
        createdAt: base.add(const Duration(minutes: 15)),
      ),
    );
  }
  if (o.status == OrderStatus.delivered) {
    list.add(
      OrderEvent(
        id: 4,
        userId: o.assignedTo,
        kind: 'delivered',
        note: 'Amepokea mwenyewe',
        createdAt: base.add(const Duration(minutes: 55)),
      ),
    );
  }
  if (o.status == OrderStatus.shipped) {
    list.add(
      OrderEvent(
        id: 5,
        userId: o.assignedTo,
        kind: 'shipped',
        note: 'Mzigo umetumwa kupitia ${o.transporter} (namba ${o.trackingNo})',
        createdAt: base.add(const Duration(minutes: 50)),
      ),
    );
    list.add(
      OrderEvent(
        id: 6,
        userId: o.assignedTo,
        kind: o.smsStatus == SmsStatus.sent ? 'sms_sent' : 'sms_failed',
        note: o.smsStatus == SmsStatus.sent
            ? 'SMS ya risiti imetumwa kwa ${o.customerPhone}'
            : 'SMS imeshindwa: ${o.smsError}',
        createdAt: base.add(const Duration(minutes: 51)),
      ),
    );
  }
  return list;
}

List<OrderComment> _comments(int orderId) => orderId == 106
    ? [
        OrderComment(id: 1, userId: 'u4', body: 'Mteja anauliza basi litafika saa ngapi?', createdAt: _ago(80)),
        OrderComment(id: 2, userId: 'u3', body: 'Kesho asubuhi saa 2, nimemwambia.', createdAt: _ago(75)),
      ]
    : const [];

/// Inabadilisha providers zote za Supabase na data ya mfano.
List<Override> demoOverrides() => [
  profilesProvider.overrideWith((ref) => Stream.value({for (final p in _people) p.id: p})),
  myProfileProvider.overrideWithValue(demoMe),
  channelsProvider.overrideWith((ref) => Stream.value(_channels)),
  messagesProvider.overrideWith((ref, id) => Stream.value(_messages.where((m) => m.channelId == id).toList())),
  lastMessagesProvider.overrideWith((ref) {
    final out = <int, Message>{};
    for (final m in _messages.reversed) {
      out.putIfAbsent(m.channelId, () => m);
    }
    return Stream.value(out);
  }),
  ordersProvider.overrideWith(
    (ref) => Stream.value(
      _orders
          .where(
            (o) => switch (demoMe.role) {
              Role.delivery => o.deliveryType == DeliveryType.mjini,
              Role.shipping => o.deliveryType == DeliveryType.mkoani,
              _ => true,
            },
          )
          .toList(),
    ),
  ),
  orderEventsProvider.overrideWith((ref, id) => Stream.value(_events(id))),
  typingRoomProvider.overrideWith((ref, id) {
    final room = _DemoTypingRoom(id, demoMe.id)..start();
    ref.onDispose(room.dispose);
    return room;
  }),
  orderCommentsProvider.overrideWith((ref, id) => Stream.value(_comments(id))),
  // Kuchelewa kidogo ili picha ndogo ya blur ionekane kama mtandaoni.
  signedUrlProvider.overrideWith((ref, f) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return 'demo/risiti.png';
  }),
];

/// Picha ndogo (24px) ya risiti ya mfano, kwa blur placeholder.
const _risitiThumb =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA0JCgsKCA0LCgsODg0PEyAVExISEyccHhcgLikxMC4pLSwzOko+MzZGNywtQFdBRkxOUlNSMj5aYVpQYEpRUk//2wBDAQ4ODhMREyYVFSZPNS01T09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0//wAARCAAgABgDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDSTwNOBs+1WxIGMmE1HJ4GmfCLeRKwOMiFufqa7pf9e3HWoChaZtijcGznA/wrPkRHsYHF/wDCvbr/AKCEH/fs0V3yFiPmXafrmilyRF7GAxADK3HI96iKMzuydVbtj/GrAXBJB601kUZck8c9TVmpJRUSTBnCkrk9MHNFA2rH/9k=';

/// Demo: mfanyakazi "anaandika" kwa sekunde chache kila baada ya muda.
class _DemoTypingRoom extends TypingRoom {
  _DemoTypingRoom(super.channelId, super.myId);
  Timer? _loop;

  @override
  void start() {
    final who = {1: 'u5', 2: 'u2', 3: 'u3'}[channelId] ?? 'u4';
    void burst() {
      for (var i = 0; i < 3; i++) {
        Timer(Duration(seconds: i), () => heard(who));
      }
    }

    Timer(const Duration(seconds: 2), burst);
    _loop = Timer.periodic(const Duration(seconds: 16), (_) => burst());
  }

  @override
  void ping() {}

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }
}
