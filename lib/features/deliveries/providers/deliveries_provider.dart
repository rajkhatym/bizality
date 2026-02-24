import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/delivery.dart';

class DeliveriesNotifier extends StateNotifier<List<Delivery>> {
  DeliveriesNotifier() : super(_mockDeliveries);

  void updateStatus(String deliveryId, DeliveryStatus status) {
    state = [
      for (final delivery in state)
        if (delivery.id == deliveryId)
          delivery.copyWith(status: status)
        else
          delivery,
    ];
  }
}

final deliveriesProvider = StateNotifierProvider<DeliveriesNotifier, List<Delivery>>((ref) {
  return DeliveriesNotifier();
});

// Filtered providers
final pendingDeliveriesProvider = Provider<List<Delivery>>((ref) {
  final deliveries = ref.watch(deliveriesProvider);
  return deliveries.where((d) => d.status == DeliveryStatus.pending).toList();
});

final acceptedDeliveriesProvider = Provider<List<Delivery>>((ref) {
  final deliveries = ref.watch(deliveriesProvider);
  return deliveries.where((d) => d.status == DeliveryStatus.accepted).toList();
});

final deliveredDeliveriesProvider = Provider<List<Delivery>>((ref) {
  final deliveries = ref.watch(deliveriesProvider);
  return deliveries.where((d) => d.status == DeliveryStatus.delivered).toList();
});

final failedDeliveriesProvider = Provider<List<Delivery>>((ref) {
  final deliveries = ref.watch(deliveriesProvider);
  return deliveries.where((d) => d.status == DeliveryStatus.failed).toList();
});

// Mock data
final _mockDeliveries = [
  Delivery(
    id: '1',
    deliveryNumber: 'DEL-20260223-001',
    customerName: 'John Mwangi',
    customerPhone: '0712345678',
    address: 'Mikocheni, Dar es Salaam',
    amount: 65000,
    status: DeliveryStatus.pending,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  Delivery(
    id: '2',
    deliveryNumber: 'DEL-20260223-002',
    customerName: 'Jane Kamau',
    customerPhone: '0723456789',
    address: 'Masaki, Dar es Salaam',
    amount: 500000,
    status: DeliveryStatus.pending,
    createdAt: DateTime.now().subtract(const Duration(hours: 1)),
  ),
  Delivery(
    id: '3',
    deliveryNumber: 'DEL-20260223-003',
    customerName: 'Peter Njoroge',
    customerPhone: '0734567890',
    address: 'Kimara, Dar es Salaam',
    amount: 76000,
    status: DeliveryStatus.accepted,
    createdAt: DateTime.now().subtract(const Duration(hours: 3)),
  ),
];
