import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../../../core/local_db_helper.dart';
import '../models/product_model.dart';

/// Exception khusus repository katalog dengan pesan ramah pengguna.
class CatalogRepositoryException implements Exception {
  const CatalogRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository untuk mengambil data katalog produk dari Supabase (`public.products`)
/// serta mengelola wishlist offline pada SQLite (`wishlist_items`).
class CatalogRepository {
  CatalogRepository({
    this.client,
    LocalDbHelper? localDb,
  }) : _localDb = localDb ?? LocalDbHelper.instance;

  static const String _wishlistTable = 'wishlist_items';

  final SupabaseClient? client;
  final LocalDbHelper _localDb;

  SupabaseClient _resolveClient() {
    if (client != null) {
      return client!;
    }
    if (!EnvConfig.isConfigured) {
      throw const CatalogRepositoryException(
        'Konfigurasi server belum tersedia. Jalankan aplikasi dengan '
        'SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }
    return Supabase.instance.client;
  }

  /// Mengambil daftar produk berstatus `active`, diurutkan dari yang terbaru.
  Future<List<ProductModel>> fetchActiveProducts({int? limit}) async {
    try {
      final client = _resolveClient();
      var query = client
          .from('products')
          .select()
          .eq('status', 'active')
          .order('created_at', ascending: false);

      if (limit != null && limit > 0) {
        query = query.limit(limit);
      }

      final response = await query;
      final rows = List<Map<String, dynamic>>.from(response as List<dynamic>);
      return rows.map(ProductModel.fromJson).toList();
    } on CatalogRepositoryException {
      rethrow;
    } on PostgrestException catch (error) {
      throw CatalogRepositoryException(
        error.message.isNotEmpty
            ? 'Gagal mengambil data produk: ${error.message}'
            : 'Gagal mengambil data produk dari server.',
      );
    } on SocketException {
      throw const CatalogRepositoryException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } catch (_) {
      throw const CatalogRepositoryException(
        'Terjadi kendala saat memuat katalog. Silakan coba beberapa saat lagi.',
      );
    }
  }

  /// Mencari dan menyaring produk aktif dari tabel Supabase `products`.
  Future<List<ProductModel>> searchProducts({
    String? query,
    String? categoryId,
    String? condition,
    int? minPrice,
    int? maxPrice,
    CatalogSortOption sortBy = CatalogSortOption.newest,
  }) async {
    try {
      final client = _resolveClient();
      var filterQuery = client
          .from('products')
          .select()
          .eq('status', 'active');

      final trimmedQuery = query?.trim() ?? '';
      if (trimmedQuery.isNotEmpty) {
        final safeKeyword = _sanitizePostgrestValue(trimmedQuery);
        filterQuery = filterQuery.or(
          'title.ilike.%$safeKeyword%,'
          'description.ilike.%$safeKeyword%,'
          'city.ilike.%$safeKeyword%',
        );
      }

      if (categoryId != null && categoryId.trim().isNotEmpty) {
        final category = findCatalogCategoryById(categoryId.trim());
        final candidates = category != null
            ? <String>{
                category.label,
                category.id,
                ...category.aliases,
              }
            : <String>{categoryId.trim()};
        final categoryOr = candidates
            .map((value) => 'category.ilike.${_sanitizePostgrestValue(value)}')
            .join(',');
        filterQuery = filterQuery.or(categoryOr);
      }

      if (condition != null && condition.trim().isNotEmpty) {
        filterQuery = filterQuery.ilike('condition', condition.trim());
      }

      if (minPrice != null) {
        filterQuery = filterQuery.gte('price', minPrice);
      }

      if (maxPrice != null) {
        filterQuery = filterQuery.lte('price', maxPrice);
      }

      final PostgrestTransformBuilder<PostgrestList> orderedQuery;
      switch (sortBy) {
        case CatalogSortOption.newest:
          orderedQuery = filterQuery.order('created_at', ascending: false);
        case CatalogSortOption.lowestPrice:
          orderedQuery = filterQuery
              .order('price', ascending: true)
              .order('created_at', ascending: false);
        case CatalogSortOption.highestPrice:
          orderedQuery = filterQuery
              .order('price', ascending: false)
              .order('created_at', ascending: false);
      }

      final response = await orderedQuery;
      final rows = List<Map<String, dynamic>>.from(response as List<dynamic>);
      return rows.map(ProductModel.fromJson).toList();
    } on CatalogRepositoryException {
      rethrow;
    } on PostgrestException catch (error) {
      throw CatalogRepositoryException(
        error.message.isNotEmpty
            ? 'Gagal mencari data produk: ${error.message}'
            : 'Gagal mencari data produk dari server.',
      );
    } on SocketException {
      throw const CatalogRepositoryException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } catch (_) {
      throw const CatalogRepositoryException(
        'Terjadi kendala saat mencari produk. Silakan coba beberapa saat lagi.',
      );
    }
  }

  /// Mengambil satu produk berdasarkan `id` dari Supabase (`public.products`).
  Future<ProductModel?> fetchProductById(String productId) async {
    try {
      final supabase = _resolveClient();
      final response = await supabase
          .from('products')
          .select()
          .eq('id', productId)
          .maybeSingle();

      if (response == null) return null;
      return ProductModel.fromJson(Map<String, dynamic>.from(response));
    } on CatalogRepositoryException {
      rethrow;
    } on PostgrestException catch (error) {
      throw CatalogRepositoryException(
        error.message.isNotEmpty
            ? 'Gagal memuat detail produk: ${error.message}'
            : 'Gagal memuat detail produk dari server.',
      );
    } on SocketException {
      throw const CatalogRepositoryException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } catch (_) {
      throw const CatalogRepositoryException(
        'Terjadi kendala saat memuat detail produk.',
      );
    }
  }

  /// Membaca seluruh item wishlist dari tabel SQLite lokal `wishlist_items`.
  Future<List<WishlistItemModel>> fetchWishlistItems() async {
    try {
      final db = await _localDb.database;
      final rows = await db.query(
        _wishlistTable,
        orderBy: 'saved_at DESC',
      );
      return rows.map(WishlistItemModel.fromMap).toList();
    } catch (_) {
      throw const CatalogRepositoryException(
        'Gagal membaca daftar barang disukai dari penyimpanan lokal.',
      );
    }
  }

  /// Memeriksa apakah produk dengan [productId] tersimpan di wishlist lokal.
  Future<bool> isInWishlist(String productId) async {
    try {
      final db = await _localDb.database;
      final rows = await db.query(
        _wishlistTable,
        columns: const <String>['product_id'],
        where: 'product_id = ?',
        whereArgs: <Object?>[productId],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      throw const CatalogRepositoryException(
        'Gagal memeriksa status wishlist pada penyimpanan lokal.',
      );
    }
  }

  /// Menyimpan produk ke tabel SQLite lokal `wishlist_items`.
  Future<void> addToWishlist(ProductModel product) async {
    try {
      final db = await _localDb.database;
      final item = WishlistItemModel.fromProduct(product);
      await db.insert(
        _wishlistTable,
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
      throw const CatalogRepositoryException(
        'Gagal menyimpan barang ke daftar disukai.',
      );
    }
  }

  /// Menghapus produk dari tabel SQLite lokal `wishlist_items`.
  Future<void> removeFromWishlist(String productId) async {
    try {
      final db = await _localDb.database;
      await db.delete(
        _wishlistTable,
        where: 'product_id = ?',
        whereArgs: <Object?>[productId],
      );
    } catch (_) {
      throw const CatalogRepositoryException(
        'Gagal menghapus barang dari daftar disukai.',
      );
    }
  }

  /// Menghapus karakter pemisah filter PostgREST agar query `.or()` tetap aman.
  String _sanitizePostgrestValue(String value) {
    return value.replaceAll(RegExp(r'[(),]'), ' ').trim();
  }
}
