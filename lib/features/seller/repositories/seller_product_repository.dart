import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/seller_product.dart';

/// Exception khusus operasi repository katalog seller.
class SellerRepositoryException implements Exception {
  const SellerRepositoryException(
    this.message, {
    this.isNetworkError = false,
    this.isAuthError = false,
  });

  final String message;
  final bool isNetworkError;
  final bool isAuthError;

  @override
  String toString() => message;
}

/// Kontrak repository untuk manajemen produk milik seller yang sedang login.
abstract class SellerProductRepository {
  Future<List<SellerProduct>> fetchMyProducts();

  Future<SellerProduct> updateProductStatus({
    required String productId,
    required SellerProductStatus status,
  });

  Future<void> deleteProduct(String productId);
}

/// Implementasi Supabase untuk `SellerProductRepository` dengan kepatuhan RLS.
class SupabaseSellerProductRepository implements SellerProductRepository {
  SupabaseSellerProductRepository({this._client});

  final SupabaseClient? _client;

  SupabaseClient _resolveClient() {
    if (_client != null) return _client;
    if (!EnvConfig.isConfigured) {
      throw const SellerRepositoryException(
        'Konfigurasi Supabase belum diatur. Jalankan aplikasi dengan '
        '--dart-define=SUPABASE_URL=... dan --dart-define=SUPABASE_ANON_KEY=...',
      );
    }
    try {
      return Supabase.instance.client;
    } on AssertionError {
      throw const SellerRepositoryException(
        'Layanan Supabase belum diinisialisasi.',
      );
    }
  }

  String _requireCurrentSellerId(SupabaseClient client) {
    final user = client.auth.currentUser;
    if (user == null) {
      throw const SellerRepositoryException(
        'Silakan masuk terlebih dahulu untuk mengelola katalog toko Anda.',
      );
    }
    return user.id;
  }

  @override
  Future<List<SellerProduct>> fetchMyProducts() async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final rows = await client
          .from('products')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);

      return rows.map(SellerProduct.fromMap).toList();
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memuat daftar produk toko.'),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException('Gagal memverifikasi sesi: ${e.message}');
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      throw const SellerRepositoryException(
        'Terjadi gangguan koneksi saat memuat katalog toko. Coba lagi.',
      );
    }
  }

  @override
  Future<SellerProduct> updateProductStatus({
    required String productId,
    required SellerProductStatus status,
  }) async {
    if (!status.isToggleable && status != SellerProductStatus.sold) {
      throw const SellerRepositoryException('Status produk tidak valid.');
    }
    if (status == SellerProductStatus.sold) {
      throw const SellerRepositoryException(
        'Status hanya dapat diubah antara Aktif dan Nonaktif.',
      );
    }

    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final updated = await client
          .from('products')
          .update({'status': status.value})
          .eq('id', productId)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle();

      if (updated == null) {
        throw const SellerRepositoryException(
          'Produk tidak ditemukan atau Anda tidak memiliki akses untuk mengubahnya.',
        );
      }

      return SellerProduct.fromMap(updated);
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memperbarui status produk.'),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException('Sesi tidak valid: ${e.message}');
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      throw const SellerRepositoryException(
        'Terjadi gangguan koneksi saat mengubah status produk.',
      );
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final deleted = await client
          .from('products')
          .delete()
          .eq('id', productId)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle();

      if (deleted == null) {
        throw const SellerRepositoryException(
          'Produk tidak ditemukan atau Anda tidak berhak menghapus produk ini.',
        );
      }
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal menghapus produk.'),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException('Sesi tidak valid: ${e.message}');
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      throw const SellerRepositoryException(
        'Terjadi gangguan koneksi saat menghapus produk.',
      );
    }
  }

  String _mapPostgrestMessage(PostgrestException e, String fallback) {
    final msg = e.message.toLowerCase();
    if (e.code == '42501' ||
        msg.contains('row-level security') ||
        msg.contains('permission denied')) {
      return 'Akses ditolak oleh aturan keamanan (RLS). Anda hanya dapat mengelola produk milik toko Anda.';
    }
    if (e.code == '23503' || msg.contains('foreign key')) {
      return 'Produk tidak dapat dihapus karena masih terkait dengan data transaksi.';
    }
    return '$fallback (${e.message})';
  }
}
