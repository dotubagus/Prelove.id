import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/product_model.dart';

/// Exception khusus repository katalog dengan pesan ramah pengguna.
class CatalogRepositoryException implements Exception {
  const CatalogRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository untuk mengambil data katalog produk dari Supabase (`public.products`).
class CatalogRepository {
  CatalogRepository({this.client});

  final SupabaseClient? client;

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

  /// Menghapus karakter pemisah filter PostgREST agar query `.or()` tetap aman.
  String _sanitizePostgrestValue(String value) {
    return value.replaceAll(RegExp(r'[(),]'), ' ').trim();
  }
}
