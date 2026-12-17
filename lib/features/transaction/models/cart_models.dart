/// Embedded product details joined from `public.products` for a cart item.
class CartProduct {
  const CartProduct({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.price,
    required this.condition,
    required this.city,
    this.imageUrl,
    this.stock = 1,
    this.status = 'active',
    this.sellerName,
  });

  final String id;
  final String sellerId;
  final String title;
  final int price;
  final String condition;
  final String city;
  final String? imageUrl;
  final int stock;
  final String status;
  final String? sellerName;

  bool get isAvailable => status == 'active' && stock > 0;

  factory CartProduct.fromMap(Map<String, dynamic> map) {
    String? sellerName;
    final profileData = map['profiles'];
    if (profileData is Map<String, dynamic>) {
      sellerName = profileData['full_name'] as String?;
    }

    return CartProduct(
      id: map['id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Produk Preloved',
      price: _parseInt(map['price']),
      condition: map['condition']?.toString() ?? 'Baik',
      city: map['city']?.toString() ?? '-',
      imageUrl: map['image_url'] as String?,
      stock: _parseInt(map['stock'], fallback: 1),
      status: map['status']?.toString() ?? 'active',
      sellerName: sellerName ?? map['seller_name'] as String?,
    );
  }
}

/// A shopping cart entry mapped from Supabase `public.cart_items`.
class CartItem {
  const CartItem({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.product,
    required this.createdAt,
    this.agreedPrice,
  });

  final String id;
  final String userId;
  final String productId;
  final int quantity;
  final int? agreedPrice;
  final DateTime createdAt;
  final CartProduct product;

  /// True when an approved negotiated price applies to this cart item.
  bool get hasAgreedPrice => agreedPrice != null && agreedPrice! > 0;

  /// Effective price per unit (negotiated price if present, otherwise catalog price).
  int get effectiveUnitPrice => hasAgreedPrice ? agreedPrice! : product.price;

  /// Total price for this cart item line (`effectiveUnitPrice * quantity`).
  int get lineTotal => effectiveUnitPrice * quantity;

  bool get isAvailable => product.isAvailable;

  int get maxQuantity => product.stock > 0 ? product.stock : 1;

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    DateTime parsedCreatedAt;
    if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final rawProduct = map['products'];
    final productMap = rawProduct is Map<String, dynamic>
        ? rawProduct
        : <String, dynamic>{};

    final rawAgreedPrice = map['agreed_price'];

    return CartItem(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      productId: map['product_id']?.toString() ?? '',
      quantity: _parseInt(map['quantity'], fallback: 1),
      agreedPrice:
          rawAgreedPrice == null ? null : _parseInt(rawAgreedPrice),
      createdAt: parsedCreatedAt.toLocal(),
      product: CartProduct.fromMap(productMap),
    );
  }

  CartItem copyWith({
    String? id,
    String? userId,
    String? productId,
    int? quantity,
    int? agreedPrice,
    DateTime? createdAt,
    CartProduct? product,
  }) {
    return CartItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      agreedPrice: agreedPrice ?? this.agreedPrice,
      createdAt: createdAt ?? this.createdAt,
      product: product ?? this.product,
    );
  }
}

/// Calculated checkout price breakdown for selected shopping cart items.
class CartPriceSummary {
  const CartPriceSummary({
    required this.selectedItemCount,
    required this.selectedTotalQuantity,
    required this.subtotal,
    required this.serviceFee,
    required this.taxAmount,
    required this.totalAmount,
    this.serviceFeeRate = defaultServiceFeeRate,
    this.taxRate = defaultTaxRate,
  });

  /// Default platform service fee rate (2%).
  static const double defaultServiceFeeRate = 0.02;

  /// Default Indonesian VAT / PPN rate (11%).
  static const double defaultTaxRate = 0.11;

  static const CartPriceSummary empty = CartPriceSummary(
    selectedItemCount: 0,
    selectedTotalQuantity: 0,
    subtotal: 0,
    serviceFee: 0,
    taxAmount: 0,
    totalAmount: 0,
  );

  final int selectedItemCount;
  final int selectedTotalQuantity;
  final int subtotal;
  final int serviceFee;
  final int taxAmount;
  final int totalAmount;
  final double serviceFeeRate;
  final double taxRate;

  /// Computes subtotal, service fee, PPN 11%, and grand total from [items].
  factory CartPriceSummary.fromItems(
    Iterable<CartItem> items, {
    double serviceFeeRate = defaultServiceFeeRate,
    double taxRate = defaultTaxRate,
  }) {
    var itemCount = 0;
    var totalQuantity = 0;
    var subtotal = 0;

    for (final item in items) {
      itemCount += 1;
      totalQuantity += item.quantity;
      subtotal += item.lineTotal;
    }

    if (subtotal <= 0) {
      return CartPriceSummary(
        selectedItemCount: itemCount,
        selectedTotalQuantity: totalQuantity,
        subtotal: 0,
        serviceFee: 0,
        taxAmount: 0,
        totalAmount: 0,
        serviceFeeRate: serviceFeeRate,
        taxRate: taxRate,
      );
    }

    final serviceFee = (subtotal * serviceFeeRate).round();
    final taxAmount = (subtotal * taxRate).round();
    final totalAmount = subtotal + serviceFee + taxAmount;

    return CartPriceSummary(
      selectedItemCount: itemCount,
      selectedTotalQuantity: totalQuantity,
      subtotal: subtotal,
      serviceFee: serviceFee,
      taxAmount: taxAmount,
      totalAmount: totalAmount,
      serviceFeeRate: serviceFeeRate,
      taxRate: taxRate,
    );
  }
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}
