import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/deliveries_provider.dart';
import '../models/delivery.dart';

class DeliveriesPage extends ConsumerWidget {
  const DeliveriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingCount = ref.watch(pendingDeliveriesProvider).length;
    final acceptedCount = ref.watch(acceptedDeliveriesProvider).length;
    final deliveredCount = ref.watch(deliveredDeliveriesProvider).length;
    final failedCount = ref.watch(failedDeliveriesProvider).length;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Deliveries'),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Pending ($pendingCount)'),
              Tab(text: 'Accepted ($acceptedCount)'),
              Tab(text: 'Delivered ($deliveredCount)'),
              Tab(text: 'Failed ($failedCount)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _DeliveryList(deliveries: ref.watch(pendingDeliveriesProvider)),
            _DeliveryList(deliveries: ref.watch(acceptedDeliveriesProvider)),
            _DeliveryList(deliveries: ref.watch(deliveredDeliveriesProvider)),
            _DeliveryList(deliveries: ref.watch(failedDeliveriesProvider)),
          ],
        ),
      ),
    );
  }
}

class _DeliveryList extends StatelessWidget {
  final List<Delivery> deliveries;

  const _DeliveryList({required this.deliveries});

  @override
  Widget build(BuildContext context) {
    if (deliveries.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No deliveries', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: deliveries.length,
      itemBuilder: (context, index) {
        final delivery = deliveries[index];
        return _DeliveryCard(delivery: delivery);
      },
    );
  }
}

class _DeliveryCard extends ConsumerWidget {
  final Delivery delivery;

  const _DeliveryCard({required this.delivery});

  Color _getStatusColor() {
    switch (delivery.status) {
      case DeliveryStatus.pending:
        return Colors.orange;
      case DeliveryStatus.accepted:
        return Colors.blue;
      case DeliveryStatus.delivered:
        return Colors.green;
      case DeliveryStatus.failed:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          _showDeliveryDetails(context, ref);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor().withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: _getStatusColor()),
                    ),
                    child: Text(
                      delivery.status.displayName.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    delivery.deliveryNumber,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      delivery.customerName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(delivery.customerPhone),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      delivery.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Amount:', style: TextStyle(fontSize: 13)),
                    Text(
                      'TZS ${delivery.amount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeliveryDetails(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(delivery.deliveryNumber),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${delivery.customerName}'),
            Text('Phone: ${delivery.customerPhone}'),
            Text('Address: ${delivery.address}'),
            Text('Amount: TZS ${delivery.amount.toStringAsFixed(0)}'),
            const SizedBox(height: 16),
            Text('Status: ${delivery.status.displayName}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (delivery.status == DeliveryStatus.pending)
            ElevatedButton(
              onPressed: () {
                ref.read(deliveriesProvider.notifier).updateStatus(
                      delivery.id,
                      DeliveryStatus.accepted,
                    );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Delivery accepted')),
                );
              },
              child: const Text('Accept'),
            ),
          if (delivery.status == DeliveryStatus.accepted)
            ElevatedButton(
              onPressed: () {
                ref.read(deliveriesProvider.notifier).updateStatus(
                      delivery.id,
                      DeliveryStatus.delivered,
                    );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Marked as delivered'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Mark Delivered'),
            ),
        ],
      ),
    );
  }
}
