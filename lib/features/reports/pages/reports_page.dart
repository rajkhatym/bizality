import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/reports_provider.dart';
import '../models/sales_summary.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailySales = ref.watch(dailySalesProvider);
    final weeklySales = ref.watch(weeklySalesProvider);
    final monthlySales = ref.watch(monthlySalesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Reports'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Today
          _SalesPeriodCard(
            title: 'Today\'s Sales',
            sales: dailySales,
            color: Colors.blue,
            icon: Icons.today,
          ),
          const SizedBox(height: 12),
          
          // This Week
          _SalesPeriodCard(
            title: 'This Week',
            sales: weeklySales,
            color: Colors.purple,
            icon: Icons.calendar_view_week,
          ),
          const SizedBox(height: 12),
          
          // This Month
          _SalesPeriodCard(
            title: 'This Month',
            sales: monthlySales,
            color: Colors.green,
            icon: Icons.calendar_month,
          ),
          const SizedBox(height: 24),
          
          // Quick Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick Stats',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 24),
                  _StatRow(
                    label: 'Total Revenue (Month)',
                    value: 'TZS ${NumberFormat('#,###').format(monthlySales.totalSales)}',
                    color: Colors.green,
                  ),
                  const SizedBox(height: 12),
                  _StatRow(
                    label: 'Total Orders (Month)',
                    value: '${monthlySales.orderCount}',
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  _StatRow(
                    label: 'Average Order Value',
                    value: 'TZS ${NumberFormat('#,###').format(monthlySales.averageOrderValue)}',
                    color: Colors.orange,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SalesPeriodCard extends StatelessWidget {
  final String title;
  final SalesSummary sales;
  final Color color;
  final IconData icon;

  const _SalesPeriodCard({
    required this.title,
    required this.sales,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Sales',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      Text(
                        'TZS ${NumberFormat('#,###').format(sales.totalSales)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Orders',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    Text(
                      '${sales.orderCount}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Avg: TZS ${NumberFormat('#,###').format(sales.averageOrderValue)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey[700]),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
