/// Status pesanan sesuai constraint `public.orders.status` di Supabase.
enum SellerOrderStatus {
  pending('pending', 'Menunggu'),
  packed('packed', 'Dikemas'),
  shipped('shipped', 'Dikirim'),
  completed('completed', 'Selesai'),
  cancelled('cancelled', 'Dibatalkan');

  const SellerOrderStatus(this.value, this.label);

  final String value;
  final String label;

  static SellerOrderStatus fromString(String? raw) {
    switch (raw) {
      case 'packed':
        return SellerOrderStatus.packed;
      case 'shipped':
        return SellerOrderStatus.shipped;
      case 'completed':
        return SellerOrderStatus.completed;
      case 'cancelled':
        return SellerOrderStatus.cancelled;
      case 'pending':
      default:
        return SellerOrderStatus.pending;
    }
  }
}

/// Representasi baris tabel `public.orders` beserta hasil lookup produk & pembeli.
class SellerOrder {
  const SellerOrder({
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
    this.courier,
    required this.shippingAddress,
    this.trackingNumber,
    required this.status,
    this.createdAt,
    this.productTitle,
    this.productImageUrl,
    this.buyerName,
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
  final SellerOrderStatus status;
  final DateTime? createdAt;

  // Field lookup opsional untuk tampilan UI.
  final String? productTitle;
  final String? productImageUrl;
  final String? buyerName;

  bool get hasTrackingNumber =>
      trackingNumber != null && trackingNumber!.trim().isNotEmpty;

  String get displayProductTitle =>
      (productTitle != null && productTitle!.trim().isNotEmpty)
          ? productTitle!.trim()
          : 'Produk Preloved';

  String get displayBuyerName =>
      (buyerName != null && buyerName!.trim().isNotEmpty)
          ? buyerName!.trim()
          : 'Pembeli';

  String get displayCourier =>
      (courier != null && courier!.trim().isNotEmpty)
          ? courier!.trim()
          : 'Kurir belum dipilih';

  String get formattedSubtotal => formatRupiah(subtotal);
  String get formattedShippingCost => formatRupiah(shippingCost);
  String get formattedTotal => formatRupiah(totalAmount);

  String get formattedDate {
    final dt = createdAt?.toLocal();
    if (dt == null) return '-';
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year}, $hour:$minute';
  }

  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${isNegative ? '-' : ''}Rp $buffer';
  }

  factory SellerOrder.fromMap(
    Map<String, dynamic> map, {
    String? fallbackProductTitle,
    String? fallbackProductImageUrl,
    String? fallbackBuyerName,
  }) {
    final productJoin = map['products'];
    final buyerJoin = map['buyer'] ?? map['profiles'];

    String? resolvedTitle = fallbackProductTitle;
    String? resolvedImage = fallbackProductImageUrl;
    if (productJoin is Map) {
      resolvedTitle ??= productJoin['title']?.toString();
      resolvedImage ??= productJoin['image_url']?.toString();
    }

    String? resolvedBuyer = fallbackBuyerName;
    if (buyerJoin is Map) {
      resolvedBuyer ??= buyerJoin['full_name']?.toString();
    }

    return SellerOrder(
      id: (map['id'] ?? '').toString(),
      invoiceCode: (map['invoice_code'] ?? '').toString(),
      buyerId: (map['buyer_id'] ?? '').toString(),
      sellerId: (map['seller_id'] ?? '').toString(),
      productId: (map['product_id'] ?? '').toString(),
      subtotal: _parseInt(map['subtotal']),
      shippingCost: _parseInt(map['shipping_cost']),
      serviceFee: _parseInt(map['service_fee']),
      taxAmount: _parseInt(map['tax_amount']),
      totalAmount: _parseInt(map['total_amount']),
      courier: map['courier']?.toString(),
      shippingAddress: (map['shipping_address'] ?? '').toString(),
      trackingNumber: map['tracking_number']?.toString(),
      status: SellerOrderStatus.fromString(map['status']?.toString()),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      productTitle: resolvedTitle,
      productImageUrl: resolvedImage,
      buyerName: resolvedBuyer,
    );
  }

  SellerOrder copyWith({
    String? id,
    String? invoiceCode,
    String? buyerId,
    String? sellerId,
    String? productId,
    int? subtotal,
    int? shippingCost,
    int? serviceFee,
    int? taxAmount,
    int? totalAmount,
    String? courier,
    String? shippingAddress,
    String? trackingNumber,
    SellerOrderStatus? status,
    DateTime? createdAt,
    String? productTitle,
    String? productImageUrl,
    String? buyerName,
  }) {
    return SellerOrder(
      id: id ?? this.id,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      buyerId: buyerId ?? this.buyerId,
      sellerId: sellerId ?? this.sellerId,
      productId: productId ?? this.productId,
      subtotal: subtotal ?? this.subtotal,
      shippingCost: shippingCost ?? this.shippingCost,
      serviceFee: serviceFee ?? this.serviceFee,
      taxAmount: taxAmount ?? this.taxAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      courier: courier ?? this.courier,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      productTitle: productTitle ?? this.productTitle,
      productImageUrl: productImageUrl ?? this.productImageUrl,
      buyerName: buyerName ?? this.buyerName,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
