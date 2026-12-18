import 'product_model.dart';

/// Model ulasan & rating pembeli untuk produk/penjual (`public.reviews`).
class ProductReview {
  const ProductReview({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.buyerId,
    required this.sellerId,
    required this.rating,
    this.comment,
    this.buyerName,
    this.productTitle,
    this.createdAt,
  });

  final String id;
  final String orderId;
  final String productId;
  final String buyerId;
  final String sellerId;
  final int rating;
  final String? comment;
  final String? buyerName;
  final String? productTitle;
  final DateTime? createdAt;

  String get displayBuyerName =>
      (buyerName != null && buyerName!.trim().isNotEmpty)
          ? buyerName!.trim()
          : 'Pembeli Prelove';

  factory ProductReview.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'];
    final product = map['products'];
    return ProductReview(
      id: map['id']?.toString() ?? '',
      orderId: map['order_id']?.toString() ?? '',
      productId: map['product_id']?.toString() ?? '',
      buyerId: map['buyer_id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      rating: (map['rating'] is num)
          ? (map['rating'] as num).toInt().clamp(1, 5)
          : 5,
      comment: map['comment']?.toString(),
      buyerName: profile is Map ? profile['full_name']?.toString() : null,
      productTitle: product is Map ? product['title']?.toString() : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}

/// Data lengkap halaman profil toko publik (`SellerPublicProfileScreen`).
class SellerStoreProfile {
  const SellerStoreProfile({
    required this.sellerId,
    required this.storeName,
    required this.ownerName,
    this.city,
    this.avatarUrl,
    this.isVerified = false,
    required this.products,
    required this.reviews,
  });

  final String sellerId;
  final String storeName;
  final String ownerName;
  final String? city;
  final String? avatarUrl;
  final bool isVerified;
  final List<ProductModel> products;
  final List<ProductReview> reviews;

  double get averageRating {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / reviews.length;
  }
}
