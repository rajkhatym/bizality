import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';

// Mock products
final productsProvider = Provider<List<Product>>((ref) {
  return [
    const Product(
      id: '1',
      name: 'Yoga Mat Premium',
      barcode: 'YM-001',
      price: 25000,
      stock: 15,
    ),
    const Product(
      id: '2',
      name: 'Dumbbell 5kg',
      barcode: 'DB-5KG',
      price: 15000,
      stock: 8,
    ),
    const Product(
      id: '3',
      name: 'Protein Shake',
      barcode: 'PS-1KG',
      price: 8000,
      stock: 50,
    ),
    const Product(
      id: '4',
      name: 'Resistance Band',
      barcode: 'RB-SET3',
      price: 12000,
      stock: 22,
    ),
  ];
});
