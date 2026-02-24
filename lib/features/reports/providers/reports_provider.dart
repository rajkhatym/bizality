import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sales_summary.dart';

// Mock analytics data
final dailySalesProvider = Provider<SalesSummary>((ref) {
  return const SalesSummary(
    totalSales: 565000,
    orderCount: 12,
    averageOrderValue: 47083,
  );
});

final weeklySalesProvider = Provider<SalesSummary>((ref) {
  return const SalesSummary(
    totalSales: 3250000,
    orderCount: 68,
    averageOrderValue: 47794,
  );
});

final monthlySalesProvider = Provider<SalesSummary>((ref) {
  return const SalesSummary(
    totalSales: 12800000,
    orderCount: 256,
    averageOrderValue: 50000,
  );
});
