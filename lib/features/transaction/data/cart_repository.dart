import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/cart_models.dart';

/// User-friendly failure for shopping cart operations.
class CartFailure implements Exception {
  const CartFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository handling Supabase `public.cart_items` operations for Screen 8 (T08).
class CartRepository {
  CartRepository({SupabaseClient? client}) : _injectedClient = client;

  static const String _cartSelectColumns =
      'id, user_id, product_id, quantity, agreed_price, created_at, '
      'products(id, seller_id, title, price, condition, city, '
      'image_url, stock, status, profiles(full_name))';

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

  /// Currently authenticated user's UUID from Supabase Auth.
  String? get currentUserId => _client?.auth.currentUser?.id;

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const CartFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }
    return client;
  }

  String _requireCurrentUserId(SupabaseClient client) {
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const CartFailure(
        'Sesi login tidak ditemukan. Silakan masuk kembali terlebih dahulu.',
      );
    }
    return userId;
  }

  /// Fetches all shopping cart items belonging to the logged-in user.
  Future<List<CartItem>> fetchCartItems() async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final rows = await client
          .from('cart_items')
          .select(_cartSelectColumns)
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => CartItem.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memuat keranjang belanja. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Inserts or updates a product entry in `public.cart_items`.
  Future<CartItem> upsertCartItem({
    required String productId,
    int quantity = 1,
    int? agreedPrice,
  }) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    if (quantity <= 0) {
      throw const CartFailure('Jumlah barang minimal 1.');
    }

    try {
      final payload = <String, dynamic>{
        'user_id': userId,
        'product_id': productId,
        'quantity': quantity,
        'agreed_price': ?agreedPrice,
      };

      final row = await client
          .from('cart_items')
          .upsert(payload, onConflict: 'user_id,product_id')
          .select(_cartSelectColumns)
          .single();

      return CartItem.fromMap(Map<String, dynamic>.from(row));
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal menambahkan produk ke keranjang. Silakan coba lagi.',
      );
    }
  }

  /// Updates the quantity of an existing cart item row.
  Future<CartItem> updateItemQuantity({
    required String cartItemId,
    required int quantity,
  }) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    if (quantity <= 0) {
      throw const CartFailure('Jumlah barang minimal 1.');
    }

    try {
      final updated = await client
          .from('cart_items')
          .update({'quantity': quantity})
          .eq('id', cartItemId)
          .eq('user_id', userId)
          .select(_cartSelectColumns)
          .single();

      return CartItem.fromMap(Map<String, dynamic>.from(updated));
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memperbarui jumlah barang di keranjang.',
      );
    }
  }

  /// Deletes a single cart item belonging to the current user.
  Future<void> removeCartItem(String cartItemId) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      await client
          .from('cart_items')
          .delete()
          .eq('id', cartItemId)
          .eq('user_id', userId);
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal menghapus barang dari keranjang. Silakan coba lagi.',
      );
    }
  }

  /// Deletes multiple cart items in one request.
  Future<void> removeCartItems(List<String> cartItemIds) async {
    if (cartItemIds.isEmpty) return;

    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      await client
          .from('cart_items')
          .delete()
          .eq('user_id', userId)
          .inFilter('id', cartItemIds);
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal menghapus barang terpilih dari keranjang.',
      );
    }
  }

  CartFailure _mapError(Object error, {required String fallback}) {
    if (error is CartFailure) return error;
    if (error is SocketException) {
      return const CartFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }
    if (error is TimeoutException) {
      return const CartFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    }
    if (error is PostgrestException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('row-level security') ||
          lower.contains('permission denied') ||
          error.code == '42501') {
        return const CartFailure(
          'Anda tidak memiliki izin untuk mengakses atau mengubah keranjang ini.',
        );
      }
      if (lower.contains('foreign key') || error.code == '23503') {
        return const CartFailure(
          'Produk yang dipilih sudah tidak tersedia.',
        );
      }
      return CartFailure(fallback);
    }

    final lower = error.toString().toLowerCase();
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out')) {
      return const CartFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }

    return CartFailure(fallback);
  }
}
