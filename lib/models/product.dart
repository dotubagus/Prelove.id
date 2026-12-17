import 'package:flutter/material.dart';

/// Brand color tokens matching the prelove.id web interface.
class PreloveColors {
  static const Color primary = Color(0xFFEA543B);
  static const Color primaryLight = Color(0xFFFFF1EE);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF5F6F8);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color negoBg = Color(0xFFD1FAE5);
  static const Color negoText = Color(0xFF047857);
  static const Color conditionBg = Color(0xFFF1F5F9);
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

class ProductItem {
  const ProductItem({
    required this.id,
    required this.title,
    required this.price,
    required this.condition,
    required this.location,
    required this.categoryId,
    required this.imageAsset,
    this.isNegotiable = false,
  });

  final String id;
  final String title;
  final String price;
  final String condition;
  final String location;
  final String categoryId;
  final String imageAsset;
  final bool isNegotiable;
}

const List<CategoryItem> initialCategories = [
  CategoryItem(
    id: 'pria',
    label: 'Pakaian Pria',
    icon: Icons.person_outline_rounded,
  ),
  CategoryItem(
    id: 'wanita',
    label: 'Pakaian Wanita',
    icon: Icons.checkroom_outlined,
  ),
  CategoryItem(
    id: 'sepatu',
    label: 'Sneaker & Sepatu',
    icon: Icons.hiking_outlined,
  ),
  CategoryItem(
    id: 'tas',
    label: 'Tas & Dompet',
    icon: Icons.shopping_bag_outlined,
  ),
  CategoryItem(
    id: 'jaket',
    label: 'Jaket & Outer',
    icon: Icons.dry_cleaning_outlined,
  ),
  CategoryItem(
    id: 'aksesoris',
    label: 'Aksesoris',
    icon: Icons.wb_sunny_outlined,
  ),
];

const List<ProductItem> initialProducts = [
  ProductItem(
    id: '1',
    title: 'VERSACE Vintage Sunburst Logo Tote Rare Handbag Shoulder Leather Bag',
    price: 'Rp 5.500.000',
    condition: 'Like New',
    location: 'BULELENG',
    categoryId: 'tas',
    imageAsset: 'assets/images/product_tote_versace.jpg',
    isNegotiable: true,
  ),
  ProductItem(
    id: '2',
    title: 'Anting Channel',
    price: 'Rp 200.000',
    condition: 'Baru',
    location: 'BULELENG',
    categoryId: 'aksesoris',
    imageAsset: 'assets/images/product_earrings.jpg',
    isNegotiable: true,
  ),
  ProductItem(
    id: '3',
    title: 'Authentic Chanel Dad Sandals',
    price: 'Rp 2.000.000',
    condition: 'Baru',
    location: 'JEMBRANA',
    categoryId: 'sepatu',
    imageAsset: 'assets/images/product_sandals.jpg',
    isNegotiable: true,
  ),
  ProductItem(
    id: '4',
    title: 'Juicy Couture Velour Hoodie - Navy Blue with Floral Embroidery',
    price: 'Rp 300.000',
    condition: 'Baru',
    location: 'JEMBRANA',
    categoryId: 'jaket',
    imageAsset: 'assets/images/product_hoodie.jpg',
    isNegotiable: false,
  ),
  ProductItem(
    id: '5',
    title: 'Tas Longcham ori',
    price: 'Rp 640.000',
    condition: 'Like New',
    location: 'BULELENG',
    categoryId: 'tas',
    imageAsset: 'assets/images/product_tote_longcham.jpg',
    isNegotiable: false,
  ),
  ProductItem(
    id: '6',
    title: 'Celana Jeans Oversize',
    price: 'Rp 130.000',
    condition: 'Baru',
    location: 'BULELENG',
    categoryId: 'pria',
    imageAsset: 'assets/images/product_jeans.jpg',
    isNegotiable: true,
  ),
];
