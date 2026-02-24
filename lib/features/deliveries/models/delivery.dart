enum DeliveryStatus {
  pending,
  accepted,
  delivered,
  failed;

  String get displayName {
    switch (this) {
      case DeliveryStatus.pending:
        return 'Pending';
      case DeliveryStatus.accepted:
        return 'Accepted';
      case DeliveryStatus.delivered:
        return 'Delivered';
      case DeliveryStatus.failed:
        return 'Failed';
    }
  }
}

class Delivery {
  final String id;
  final String deliveryNumber;
  final String customerName;
  final String customerPhone;
  final String address;
  final double amount;
  final DeliveryStatus status;
  final DateTime createdAt;

  const Delivery({
    required this.id,
    required this.deliveryNumber,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  Delivery copyWith({
    String? id,
    String? deliveryNumber,
    String? customerName,
    String? customerPhone,
    String? address,
    double? amount,
    DeliveryStatus? status,
    DateTime? createdAt,
  }) {
    return Delivery(
      id: id ?? this.id,
      deliveryNumber: deliveryNumber ?? this.deliveryNumber,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      address: address ?? this.address,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
