import 'cart_models.dart';

/// Order lifecycle status mapped to `public.orders.status`.
enum OrderStatus {
  pending('pending', 'Belum Bayar'),
  packed('packed', 'Dikemas'),
  shipped('shipped', 'Dikirim'),
  completed('completed', 'Selesai'),
  cancelled('cancelled', 'Dibatalkan');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  static OrderStatus fromString(String? raw) {
    if (raw == null || raw.isEmpty) return OrderStatus.pending;
    for (final status in OrderStatus.values) {
      if (status.value == raw.toLowerCase()) {
        return status;
      }
    }
    return OrderStatus.pending;
  }
}

/// Filter tabs displayed on the Riwayat Pesanan screen.
enum OrderStatusFilter {
  all('Semua', null),
  pending('Belum Bayar', OrderStatus.pending),
  packed('Dikemas', OrderStatus.packed),
  shipped('Dikirim', OrderStatus.shipped),
  completed('Selesai', OrderStatus.completed);

  const OrderStatusFilter(this.label, this.status);

  final String label;
  final OrderStatus? status;

  bool matches(OrderRecord order) {
    if (status == null) return true;
    return order.status == status;
  }
}

/// Supported shipping courier options for checkout.
class CourierOption {
  const CourierOption({
    required this.code,
    required this.name,
    required this.serviceName,
    required this.estimatedDays,
    required this.cost,
  });

  final String code;
  final String name;
  final String serviceName;
  final String estimatedDays;
  final int cost;

  String get displayLabel => '$name ($serviceName)';

  static const List<CourierOption> defaults = [
    CourierOption(
      code: 'JNE',
      name: 'JNE',
      serviceName: 'Reguler',
      estimatedDays: 'Estimasi 2-3 hari',
      cost: 18000,
    ),
    CourierOption(
      code: 'J&T',
      name: 'J&T',
      serviceName: 'Express',
      estimatedDays: 'Estimasi 1-3 hari',
      cost: 16000,
    ),
    CourierOption(
      code: 'SiCepat',
      name: 'SiCepat',
      serviceName: 'REG',
      estimatedDays: 'Estimasi 1-2 hari',
      cost: 15000,
    ),
  ];
}

/// Shipping address option selected during checkout.
class ShippingAddressOption {
  const ShippingAddressOption({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.address,
    required this.city,
  });

  final String id;
  final String label;
  final String recipientName;
  final String phone;
  final String address;
  final String city;

  String get formattedFullAddress {
    final parts = <String>[
      if (recipientName.trim().isNotEmpty) recipientName.trim(),
      if (phone.trim().isNotEmpty) phone.trim(),
      if (address.trim().isNotEmpty) address.trim(),
      if (city.trim().isNotEmpty) city.trim(),
    ];
    return parts.join(', ');
  }
}

/// Price breakdown for the Checkout tab including selected courier shipping fee.
class CheckoutCostBreakdown {
  const CheckoutCostBreakdown({
    required this.itemCount,
    required this.totalQuantity,
    required this.subtotal,
    required this.shippingCost,
    required this.serviceFee,
    required this.taxAmount,
    required this.totalAmount,
    this.serviceFeeRate = CartPriceSummary.defaultServiceFeeRate,
    this.taxRate = CartPriceSummary.defaultTaxRate,
  });

  static const CheckoutCostBreakdown empty = CheckoutCostBreakdown(
    itemCount: 0,
    totalQuantity: 0,
    subtotal: 0,
    shippingCost: 0,
    serviceFee: 0,
    taxAmount: 0,
    totalAmount: 0,
  );

  final int itemCount;
  final int totalQuantity;
  final int subtotal;
  final int shippingCost;
  final int serviceFee;
  final int taxAmount;
  final int totalAmount;
  final double serviceFeeRate;
  final double taxRate;

  factory CheckoutCostBreakdown.calculate({
    required List<CartItem> items,
    required CourierOption? courier,
    double serviceFeeRate = CartPriceSummary.defaultServiceFeeRate,
    double taxRate = CartPriceSummary.defaultTaxRate,
  }) {
    if (items.isEmpty) return CheckoutCostBreakdown.empty;

    final cartSummary = CartPriceSummary.fromItems(
      items,
      serviceFeeRate: serviceFeeRate,
      taxRate: taxRate,
    );
    final shippingPerItem = courier?.cost ?? 0;
    final totalShipping = shippingPerItem * items.length;
    final grandTotal = cartSummary.subtotal +
        totalShipping +
        cartSummary.serviceFee +
        cartSummary.taxAmount;

    return CheckoutCostBreakdown(
      itemCount: cartSummary.selectedItemCount,
      totalQuantity: cartSummary.selectedTotalQuantity,
      subtotal: cartSummary.subtotal,
      shippingCost: totalShipping,
      serviceFee: cartSummary.serviceFee,
      taxAmount: cartSummary.taxAmount,
      totalAmount: grandTotal,
      serviceFeeRate: serviceFeeRate,
      taxRate: taxRate,
    );
  }
}

/// A persisted order row mapped from Supabase `public.orders`.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.invoiceCode,
    required this.buyerId,
    required this.sellerId,
    required this.productId,
    required this.subtotal,
    required this.shippingCost,
    required this.serviceFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.shippingAddress,
    required this.status,
    required this.createdAt,
    this.courier,
    this.trackingNumber,
    this.productTitle = 'Produk Preloved',
    this.productImageUrl,
    this.productCondition,
    this.sellerName,
  });

  final String id;
  final String invoiceCode;
  final String buyerId;
  final String sellerId;
  final String productId;
  final int subtotal;
  final int shippingCost;
  final int serviceFee;
  final int taxAmount;
  final int totalAmount;
  final String? courier;
  final String shippingAddress;
  final String? trackingNumber;
  final OrderStatus status;
  final DateTime createdAt;
  final String productTitle;
  final String? productImageUrl;
  final String? productCondition;
  final String? sellerName;

  factory OrderRecord.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    DateTime parsedCreatedAt;
    if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    String productTitle = 'Produk Preloved';
    String? productImageUrl;
    String? productCondition;
    String? sellerName;

    final rawProduct = map['products'];
    if (rawProduct is Map<String, dynamic>) {
      productTitle = rawProduct['title']?.toString() ?? productTitle;
      productImageUrl = rawProduct['image_url'] as String?;
      productCondition = rawProduct['condition'] as String?;
      final profileData = rawProduct['profiles'];
      if (profileData is Map<String, dynamic>) {
        sellerName = profileData['full_name'] as String?;
      }
    }

    return OrderRecord(
      id: map['id']?.toString() ?? '',
      invoiceCode: map['invoice_code']?.toString() ?? '-',
      buyerId: map['buyer_id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      productId: map['product_id']?.toString() ?? '',
      subtotal: _parseInt(map['subtotal']),
      shippingCost: _parseInt(map['shipping_cost']),
      serviceFee: _parseInt(map['service_fee']),
      taxAmount: _parseInt(map['tax_amount']),
      totalAmount: _parseInt(map['total_amount']),
      courier: map['courier'] as String?,
      shippingAddress: map['shipping_address']?.toString() ?? '-',
      trackingNumber: map['tracking_number'] as String?,
      status: OrderStatus.fromString(map['status']?.toString()),
      createdAt: parsedCreatedAt.toLocal(),
      productTitle: productTitle,
      productImageUrl: productImageUrl,
      productCondition: productCondition,
      sellerName: sellerName,
    );
  }

  OrderRecord copyWith({
    OrderStatus? status,
    String? trackingNumber,
  }) {
    return OrderRecord(
      id: id,
      invoiceCode: invoiceCode,
      buyerId: buyerId,
      sellerId: sellerId,
      productId: productId,
      subtotal: subtotal,
      shippingCost: shippingCost,
      serviceFee: serviceFee,
      taxAmount: taxAmount,
      totalAmount: totalAmount,
      courier: courier,
      shippingAddress: shippingAddress,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      status: status ?? this.status,
      createdAt: createdAt,
      productTitle: productTitle,
      productImageUrl: productImageUrl,
      productCondition: productCondition,
      sellerName: sellerName,
    );
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
