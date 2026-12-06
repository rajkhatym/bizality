import 'profile.dart';

enum DeliveryType {
  mjini('mjini', 'Mjini'),
  mkoani('mkoani', 'Mikoani');

  const DeliveryType(this.value, this.label);
  final String value;
  final String label;

  static DeliveryType parse(String v) => v == 'mkoani' ? mkoani : mjini;
}

enum OrderStatus {
  newOrder('new', 'Mpya'),
  accepted('accepted', 'Imechukuliwa'),
  onTheWay('on_the_way', 'Iko njiani'),
  delivered('delivered', 'Imefika'),
  shipped('shipped', 'Imetumwa mkoani'),
  cancelled('cancelled', 'Imesitishwa');

  const OrderStatus(this.value, this.label);
  final String value;
  final String label;

  bool get isDone => this == delivered || this == shipped || this == cancelled;

  static OrderStatus parse(String v) => OrderStatus.values.firstWhere((s) => s.value == v);
}

enum SmsStatus {
  pending('pending', 'SMS inasubiri'),
  sending('sending', 'SMS inatumwa'),
  sent('sent', 'SMS imetumwa'),
  failed('failed', 'SMS imeshindwa');

  const SmsStatus(this.value, this.label);
  final String value;
  final String label;

  static SmsStatus? parse(String? v) => v == null ? null : SmsStatus.values.firstWhere((s) => s.value == v);
}

/// Hatua ambazo mtumiaji anaweza kufanya kwenye order.
enum OrderAction { accept, startDelivery, markDelivered, ship, sendSms, cancel, edit }

class Order {
  const Order({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.items,
    required this.amount,
    required this.deliveryType,
    this.region,
    required this.address,
    required this.notes,
    required this.status,
    this.assignedTo,
    required this.createdBy,
    this.transporter,
    this.trackingNo,
    this.receiptPath,
    this.smsStatus,
    this.smsError,
    required this.createdAt,
    required this.updatedAt,
    this.receiptThumb,
  });

  final int id;
  final String customerName;
  final String customerPhone;
  final String items;
  final double amount;
  final DeliveryType deliveryType;
  final String? region;
  final String address;
  final String notes;
  final OrderStatus status;
  final String? assignedTo;
  final String createdBy;
  final String? transporter;
  final String? trackingNo;
  final String? receiptPath;
  final SmsStatus? smsStatus;
  final String? smsError;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? receiptThumb;

  /// Nakala yenye hali mpya (kwa optimistic updates).
  Order withStatus(OrderStatus s, {String? assignedTo}) => Order(
        id: id,
        customerName: customerName,
        customerPhone: customerPhone,
        items: items,
        amount: amount,
        deliveryType: deliveryType,
        region: region,
        address: address,
        notes: notes,
        status: s,
        assignedTo: assignedTo ?? this.assignedTo,
        createdBy: createdBy,
        transporter: transporter,
        trackingNo: trackingNo,
        receiptPath: receiptPath,
        smsStatus: smsStatus,
        smsError: smsError,
        createdAt: createdAt,
        updatedAt: updatedAt,
        receiptThumb: receiptThumb,
      );

  String get destination => deliveryType == DeliveryType.mkoani
      ? [region, address].where((s) => s != null && s.isNotEmpty).join(', ')
      : address;

  factory Order.fromMap(Map<String, dynamic> m) => Order(
        id: m['id'] as int,
        customerName: m['customer_name'] as String,
        customerPhone: m['customer_phone'] as String,
        items: m['items'] as String,
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        deliveryType: DeliveryType.parse(m['delivery_type'] as String),
        region: m['region'] as String?,
        address: (m['address'] as String?) ?? '',
        notes: (m['notes'] as String?) ?? '',
        status: OrderStatus.parse(m['status'] as String),
        assignedTo: m['assigned_to'] as String?,
        createdBy: m['created_by'] as String,
        transporter: m['transporter'] as String?,
        trackingNo: m['tracking_no'] as String?,
        receiptPath: m['receipt_path'] as String?,
        smsStatus: SmsStatus.parse(m['sms_status'] as String?),
        smsError: m['sms_error'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
        updatedAt: DateTime.parse(m['updated_at'] as String),
        receiptThumb: m['receipt_thumb'] as String?,
      );

  /// Sheria hizi zinalingana na functions za database (accept_order, mark_shipped ...).
  List<OrderAction> actionsFor(Role role) {
    final isAdmin = role == Role.admin;
    final canWork = isAdmin ||
        (role == Role.delivery && deliveryType == DeliveryType.mjini) ||
        (role == Role.shipping && deliveryType == DeliveryType.mkoani);
    final actions = <OrderAction>[];
    if (canWork && !status.isDone) {
      if (status == OrderStatus.newOrder) actions.add(OrderAction.accept);
      if (deliveryType == DeliveryType.mjini) {
        if (status == OrderStatus.accepted) actions.add(OrderAction.startDelivery);
        if (status == OrderStatus.accepted || status == OrderStatus.onTheWay) {
          actions.add(OrderAction.markDelivered);
        }
      } else {
        actions.add(OrderAction.ship);
      }
    }
    if ((isAdmin || role == Role.shipping) &&
        status == OrderStatus.shipped &&
        smsStatus != SmsStatus.sent &&
        smsStatus != SmsStatus.sending) {
      actions.add(OrderAction.sendSms);
    }
    if (isAdmin && !status.isDone) {
      actions
        ..add(OrderAction.edit)
        ..add(OrderAction.cancel);
    }
    return actions;
  }
}

class OrderEvent {
  const OrderEvent({required this.id, this.userId, required this.kind, required this.note, required this.createdAt});

  final int id;
  final String? userId;
  final String kind;
  final String note;
  final DateTime createdAt;

  factory OrderEvent.fromMap(Map<String, dynamic> m) => OrderEvent(
        id: m['id'] as int,
        userId: m['user_id'] as String?,
        kind: m['kind'] as String,
        note: (m['note'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

class OrderComment {
  const OrderComment({
    required this.id,
    required this.userId,
    required this.body,
    required this.createdAt,
    this.clientId,
    this.pending = false,
  });

  final int id;
  final String userId;
  final String body;
  final DateTime createdAt;
  final String? clientId;
  final bool pending;

  factory OrderComment.fromMap(Map<String, dynamic> m) => OrderComment(
        id: m['id'] as int,
        userId: m['user_id'] as String,
        body: m['body'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        clientId: m['client_id'] as String?,
      );
}
