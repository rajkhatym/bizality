import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock_product.dart';

class InventoryNotifier extends StateNotifier<List<StockProduct>> {
  InventoryNotifier() : super(_mockProducts);

  void addStock(String productId, int quantity) {
    state = [
      for (final product in state)
        if (product.id == productId)
          product.copyWith(stock: product.stock + quantity)
        else
          product,
    ];
  }

  void updateStock(String productId, int newStock) {
    state = [
      for (final product in state)
        if (product.id == productId)
          product.copyWith(stock: newStock)
        else
          product,
    ];
  }

  void updateMinStock(String productId, int minStock) {
    state = [
      for (final product in state)
        if (product.id == productId)
          product.copyWith(minStock: minStock)
        else
          product,
    ];
  }
}

final inventoryProvider = StateNotifierProvider<InventoryNotifier, List<StockProduct>>((ref) {
  return InventoryNotifier();
});

// Low stock filter
final lowStockProvider = Provider<List<StockProduct>>((ref) {
  final inventory = ref.watch(inventoryProvider);
  return inventory.where((p) => p.isLowStock && !p.isOutOfStock).toList();
});

// Out of stock filter
final outOfStockProvider = Provider<List<StockProduct>>((ref) {
  final inventory = ref.watch(inventoryProvider);
  return inventory.where((p) => p.isOutOfStock).toList();
});

// Mock data
final _mockProducts = [
  const StockProduct(
    id: '1',
    name: 'Yoga Mat Premium',
    barcode: 'YM-001',
    price: 25000,
    stock: 15,
    minStock: 5,
    category: 'Accessories',
  ),
  const StockProduct(
    id: '2',
    name: 'Dumbbell 5kg',
    barcode: 'DB-5KG',
    price: 15000,
    stock: 3,
    minStock: 8,
    category: 'Weights',
  ),
  const StockProduct(
    id: '3',
    name: 'Dumbbell 10kg',
    barcode: 'DB-10KG',
    price: 20000,
    stock: 0,
    minStock: 5,
    category: 'Weights',
  ),
  const StockProduct(
    id: '4',
    name: 'Protein Shake',
    barcode: 'PS-1KG',
    price: 8000,
    stock: 50,
    minStock: 20,
    category: 'Supplements',
  ),
  const StockProduct(
    id: '5',
    name: 'Resistance Band',
    barcode: 'RB-SET3',
    price: 12000,
    stock: 22,
    minStock: 10,
    category: 'Accessories',
  ),
];
