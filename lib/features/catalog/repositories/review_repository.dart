import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';

/// Repository untuk fitur Ulasan & Halaman Profil Toko Publik.
class ReviewRepository {
  ReviewRepository({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!EnvConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Mengirim ulasan & rating untuk pesanan yang sudah selesai.
  Future<ProductReview> submitReview({
    required String orderId,
    required String productId,
    required String sellerId,
    required int rating,
    String? comment,
  }) async {
    final client = _client;
    if (client == null) {
      throw Exception('Konfigurasi Supabase belum tersedia.');
    }
    final buyerId = client.auth.currentUser?.id;
    if (buyerId == null || buyerId.isEmpty) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    final trimmedComment = comment?.trim();
    final inserted = await client
        .from('reviews')
        .upsert(
          {
            'order_id': orderId,
            'product_id': productId,
            'buyer_id': buyerId,
            'seller_id': sellerId,
            'rating': rating.clamp(1, 5),
            'comment':
                (trimmedComment != null && trimmedComment.isNotEmpty)
                    ? trimmedComment
                    : null,
          },
          onConflict: 'order_id',
        )
        .select('*, profiles!reviews_buyer_id_fkey(full_name), products(title)')
        .single();

    return ProductReview.fromMap(Map<String, dynamic>.from(inserted));
  }

  /// Mengambil daftar `order_id` yang sudah diulas oleh pembeli saat ini.
  Future<Set<String>> fetchReviewedOrderIds() async {
    final client = _client;
    final buyerId = client?.auth.currentUser?.id;
    if (client == null || buyerId == null || buyerId.isEmpty) {
      return const <String>{};
    }
    try {
      final rows = await client
          .from('reviews')
          .select('order_id')
          .eq('buyer_id', buyerId);
      return (rows as List<dynamic>)
          .map((row) => (row as Map)['order_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (_) {
      return const <String>{};
    }
  }

  /// Mengambil ringkasan rating penjual (`average`, `count`) untuk kartu penjual.
  Future<({double average, int count})> fetchSellerRatingSummary(
    String sellerId,
  ) async {
    final client = _client;
    if (client == null || sellerId.isEmpty) {
      return (average: 0.0, count: 0);
    }
    try {
      final rows = await client
          .from('reviews')
          .select('rating')
          .eq('seller_id', sellerId);
      final list = rows as List<dynamic>;
      if (list.isEmpty) return (average: 0.0, count: 0);
      var sum = 0;
      for (final raw in list) {
        final r = (raw as Map)['rating'];
        sum += r is num ? r.toInt() : 5;
      }
      return (average: sum / list.length, count: list.length);
    } catch (_) {
      return (average: 0.0, count: 0);
    }
  }

  /// Memuat profil toko publik, produk aktifnya, dan seluruh ulasan pembelinya.
  Future<SellerStoreProfile> fetchSellerPublicProfile(String sellerId) async {
    final client = _client;
    if (client == null) {
      throw Exception('Konfigurasi Supabase belum tersedia.');
    }

    final profileRow = await client
        .from('profiles')
        .select(
          'id, full_name, city, avatar_url, is_verified, role, '
          'seller_store_name, seller_verification_status',
        )
        .eq('id', sellerId)
        .maybeSingle();

    final profile = profileRow != null
        ? Map<String, dynamic>.from(profileRow)
        : <String, dynamic>{};

    final ownerName = (profile['full_name'] as String?)?.trim() ?? 'Penjual';
    final rawStoreName = (profile['seller_store_name'] as String?)?.trim();
    final storeName = (rawStoreName != null && rawStoreName.isNotEmpty)
        ? rawStoreName
        : 'Toko $ownerName';
    final isVerified = profile['is_verified'] == true ||
        profile['seller_verification_status']?.toString() == 'approved' ||
        profile['role']?.toString() == 'seller';

    final productsResponse = await client
        .from('products')
        .select()
        .eq('seller_id', sellerId)
        .eq('status', 'active')
        .gt('stock', 0)
        .order('created_at', ascending: false);

    final products = (productsResponse as List<dynamic>)
        .map((row) => ProductModel.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    List<ProductReview> reviews = const <ProductReview>[];
    try {
      final reviewsResponse = await client
          .from('reviews')
          .select(
            '*, profiles!reviews_buyer_id_fkey(full_name), products(title)',
          )
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);
      reviews = (reviewsResponse as List<dynamic>)
          .map((row) => ProductReview.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (_) {
      reviews = const <ProductReview>[];
    }

    return SellerStoreProfile(
      sellerId: sellerId,
      storeName: storeName,
      ownerName: ownerName,
      city: profile['city']?.toString(),
      avatarUrl: profile['avatar_url']?.toString(),
      isVerified: isVerified,
      products: products,
      reviews: reviews,
    );
  }
}
