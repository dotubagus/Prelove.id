/// Status produk sesuai constraint `public.products.status` di Supabase.
enum SellerProductStatus {
  active('active', 'Aktif'),
  inactive('inactive', 'Nonaktif'),
  sold('sold', 'Terjual');

  const SellerProductStatus(this.value, this.label);

  final String value;
  final String label;

  bool get isToggleable => this != SellerProductStatus.sold;

  SellerProductStatus get toggled => this == SellerProductStatus.active
      ? SellerProductStatus.inactive
      : SellerProductStatus.active;

  static SellerProductStatus fromString(String? raw) {
    switch (raw) {
      case 'inactive':
        return SellerProductStatus.inactive;
      case 'sold':
        return SellerProductStatus.sold;
      case 'active':
      default:
        return SellerProductStatus.active;
    }
  }
}

/// Representasi baris tabel `public.products` untuk manajemen katalog seller.
class SellerProduct {
  const SellerProduct({
    required this.id,
    required this.sellerId,
    required this.title,
    this.description,
    required this.category,
    required this.condition,
    required this.price,
    required this.isNegotiable,
    required this.city,
    this.imageUrl,
    required this.stock,
    required this.status,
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
  final SellerProductStatus status;
  final DateTime? createdAt;

  bool get isActive => status == SellerProductStatus.active;
  bool get isInactive => status == SellerProductStatus.inactive;
  bool get isSold => status == SellerProductStatus.sold;

  String get formattedPrice {
    final digits = price.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp $buffer';
  }

  factory SellerProduct.fromMap(Map<String, dynamic> map) {
    return SellerProduct(
      id: (map['id'] ?? '').toString(),
      sellerId: (map['seller_id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      description: map['description']?.toString(),
      category: (map['category'] ?? '').toString(),
      condition: (map['condition'] ?? '').toString(),
      price: _parseInt(map['price'], fallback: 0),
      isNegotiable: map['is_negotiable'] == true,
      city: (map['city'] ?? '').toString(),
      imageUrl: map['image_url']?.toString(),
      stock: _parseInt(map['stock'], fallback: 1),
      status: SellerProductStatus.fromString(map['status']?.toString()),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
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
      'status': status.value,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  SellerProduct copyWith({
    String? id,
    String? sellerId,
    String? title,
    String? description,
    String? category,
    String? condition,
    int? price,
    bool? isNegotiable,
    String? city,
    String? imageUrl,
    int? stock,
    SellerProductStatus? status,
    DateTime? createdAt,
  }) {
    return SellerProduct(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      price: price ?? this.price,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      city: city ?? this.city,
      imageUrl: imageUrl ?? this.imageUrl,
      stock: stock ?? this.stock,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}
