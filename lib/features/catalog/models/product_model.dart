import 'package:flutter/material.dart';

/// Model data produk preloved sesuai skema tabel `public.products` di Supabase.
class ProductModel {
  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.title,
    this.description,
    required this.category,
    required this.condition,
    required this.price,
    this.isNegotiable = false,
    required this.city,
    this.imageUrl,
    this.stock = 1,
    this.status = 'active',
    this.createdAt,
  });

  final String id;
  final String sellerId;
  final String title;
  final String? description;
  final String category;
  final String condition;
  final int price;
  final bool isNegotiable;
  final String city;
  final String? imageUrl;
  final int stock;
  final String status;
  final DateTime? createdAt;

  bool get isActive => status == 'active';

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  /// Mengembalikan harga dalam format Rupiah, contoh: `Rp 250.000`.
  String get formattedPrice => formatRupiah(price);

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final parsedStock =
        (json['stock'] is num) ? (json['stock'] as num).toInt() : 1;
    final rawStatus = json['status']?.toString().toLowerCase() ?? 'active';
    final effectiveStatus =
        (parsedStock <= 0 && rawStatus == 'active') ? 'sold' : rawStatus;
    return ProductModel(
      id: json['id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      category: json['category']?.toString() ?? '',
      condition: json['condition']?.toString() ?? '',
      price: (json['price'] is num) ? (json['price'] as num).toInt() : 0,
      isNegotiable: json['is_negotiable'] == true,
      city: json['city']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      stock: parsedStock,
      status: effectiveStatus,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'seller_id': sellerId,
      'title': title,
      'description': description,
      'category': category,
      'condition': condition,
      'price': price,
      'is_negotiable': isNegotiable,
      'city': city,
      'image_url': imageUrl,
      'stock': stock,
      'status': status,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}

/// Memformat angka integer menjadi string mata uang Rupiah (contoh: `Rp 1.500.000`).
String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final reversedIndex = digits.length - i;
    buffer.write(digits[i]);
    if (reversedIndex > 1 && reversedIndex % 3 == 1) {
      buffer.write('.');
    }
  }

  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}

/// Definisi kategori fashion pada beranda katalog Prelove.id.
class CatalogCategory {
  const CatalogCategory({
    required this.id,
    required this.label,
    required this.icon,
    this.aliases = const <String>[],
  });

  final String id;
  final String label;
  final IconData icon;
  final List<String> aliases;

  /// Mencocokkan nilai kolom `category` dari database (tidak peka huruf besar/kecil).
  bool matches(String rawCategory) {
    final normalized = rawCategory.trim().toLowerCase();
    if (normalized == label.toLowerCase() || normalized == id.toLowerCase()) {
      return true;
    }
    return aliases.any((alias) => alias.toLowerCase() == normalized);
  }
}

/// Opsi pengurutan katalog pada layar Pencarian & Filter (T05).
enum CatalogSortOption {
  newest('Terbaru'),
  lowestPrice('Termurah'),
  highestPrice('Termahal');

  const CatalogSortOption(this.label);

  final String label;
}

/// Pilihan kondisi produk sesuai skema tabel `public.products`.
const List<String> catalogConditions = <String>[
  'Baru',
  'Like New',
  'Baik',
];

/// Mencari [CatalogCategory] berdasarkan `id`, atau `null` jika tidak ditemukan.
CatalogCategory? findCatalogCategoryById(String? id) {
  if (id == null || id.isEmpty) return null;
  for (final category in catalogCategories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}

/// 6 kategori fashion resmi untuk Beranda & Katalog Terbaru (T04).
const List<CatalogCategory> catalogCategories = <CatalogCategory>[
  CatalogCategory(
    id: 'pria',
    label: 'Pakaian Pria',
    icon: Icons.person_outline_rounded,
    aliases: <String>['pakaian_pria', 'pakaian-pria'],
  ),
  CatalogCategory(
    id: 'wanita',
    label: 'Pakaian Wanita',
    icon: Icons.checkroom_outlined,
    aliases: <String>['pakaian_wanita', 'pakaian-wanita'],
  ),
  CatalogCategory(
    id: 'sepatu',
    label: 'Sneaker & Sepatu',
    icon: Icons.hiking_outlined,
    aliases: <String>['sneaker & sepatu', 'sneaker_sepatu', 'sneaker-sepatu'],
  ),
  CatalogCategory(
    id: 'tas',
    label: 'Tas & Dompet',
    icon: Icons.shopping_bag_outlined,
    aliases: <String>['tas_dompet', 'tas-dompet'],
  ),
  CatalogCategory(
    id: 'jaket',
    label: 'Jaket & Outer',
    icon: Icons.dry_cleaning_outlined,
    aliases: <String>['jaket_outer', 'jaket-outer'],
  ),
  CatalogCategory(
    id: 'aksesoris',
    label: 'Aksesoris',
    icon: Icons.wb_sunny_outlined,
  ),
];

/// Model item wishlist offline sesuai skema tabel SQLite `wishlist_items`.
class WishlistItemModel {
  const WishlistItemModel({
    required this.productId,
    required this.title,
    required this.price,
    required this.city,
    required this.condition,
    this.imageUrl,
    required this.savedAt,
  });

  final String productId;
  final String title;
  final int price;
  final String city;
  final String condition;
  final String? imageUrl;
  final DateTime savedAt;

  String get formattedPrice => formatRupiah(price);

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  factory WishlistItemModel.fromMap(Map<String, dynamic> map) {
    return WishlistItemModel(
      productId: map['product_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      price: (map['price'] is num) ? (map['price'] as num).toInt() : 0,
      city: map['city']?.toString() ?? '',
      condition: map['condition']?.toString() ?? '',
      imageUrl: map['image_url']?.toString(),
      savedAt: DateTime.tryParse(map['saved_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  factory WishlistItemModel.fromProduct(ProductModel product) {
    return WishlistItemModel(
      productId: product.id,
      title: product.title,
      price: product.price,
      city: product.city,
      condition: product.condition,
      imageUrl: product.imageUrl,
      savedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'product_id': productId,
      'title': title,
      'price': price,
      'city': city,
      'condition': condition,
      'image_url': imageUrl,
      'saved_at': savedAt.toIso8601String(),
    };
  }

  /// Konversi ke [ProductModel] ringkas agar detail tetap bisa dibuka saat offline.
  ProductModel toFallbackProduct() {
    return ProductModel(
      id: productId,
      sellerId: '',
      title: title,
      description: null,
      category: 'Fashion Preloved',
      condition: condition,
      price: price,
      isNegotiable: false,
      city: city,
      imageUrl: imageUrl,
      stock: 1,
      status: 'active',
      createdAt: savedAt,
    );
  }
}
