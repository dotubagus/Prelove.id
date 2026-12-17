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
  CatalogRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient _resolveClient() {
    if (_client != null) {
      return _client;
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
}
