import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/cart_models.dart';
import '../models/chat_models.dart';
import '../models/order_models.dart';
import 'wallet_repository.dart';

/// User-friendly failure for checkout and order history operations.
class OrderFailure implements Exception {
  const OrderFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository handling Supabase `public.orders` (plus profile address & cart lookup)
/// for Screen 9 (T09).
class OrderRepository {
  OrderRepository({SupabaseClient? client}) : _injectedClient = client;

  static const String _orderSelectColumns =
      'id, invoice_code, buyer_id, seller_id, product_id, subtotal, '
      'shipping_cost, service_fee, tax_amount, total_amount, courier, '
      'shipping_address, tracking_number, status, created_at, '
      'products(id, title, image_url, condition, city, profiles(full_name))';

  static const String _cartSelectColumns =
      'id, user_id, product_id, quantity, agreed_price, created_at, '
      'products(id, seller_id, title, price, condition, city, '
      'image_url, stock, status, profiles(full_name))';

  final SupabaseClient? _injectedClient;
  final Random _random = Random();

  SupabaseClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!EnvConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId => _client?.auth.currentUser?.id;

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const OrderFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }
    return client;
  }

  String _requireCurrentUserId(SupabaseClient client) {
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const OrderFailure(
        'Sesi login tidak ditemukan. Silakan masuk kembali terlebih dahulu.',
      );
    }
    return userId;
  }

  /// Loads the logged-in user's saved shipping address from `public.profiles`.
  Future<ShippingAddressOption?> fetchProfileAddress() async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final data = await client
          .from('profiles')
          .select('full_name, phone, address, city')
          .eq('id', userId)
          .maybeSingle();

      if (data == null) return null;

      final address = (data['address'] as String?)?.trim() ?? '';
      final city = (data['city'] as String?)?.trim() ?? '';
      if (address.isEmpty && city.isEmpty) return null;

      return ShippingAddressOption(
        id: 'profile-primary',
        label: 'Alamat Utama (Profil)',
        recipientName: (data['full_name'] as String?)?.trim() ?? 'Pembeli',
        phone: (data['phone'] as String?)?.trim() ?? '',
        address: address.isNotEmpty ? address : city,
        city: city,
      );
    } catch (_) {
      // Non-fatal: user can always add or enter a shipping address manually.
      return null;
    }
  }

  /// Fetches available cart items from `public.cart_items` when Checkout is opened
  /// without pre-selected items from Screen 8.
  Future<List<CartItem>> fetchCheckoutCartItems() async {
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
          .where((item) => item.isAvailable)
          .toList();
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memuat item checkout. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Fetches the buyer's order history from `public.orders`, newest first.
  Future<List<OrderRecord>> fetchOrderHistory() async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final rows = await client
          .from('orders')
          .select(_orderSelectColumns)
          .eq('buyer_id', userId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => OrderRecord.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memuat riwayat pesanan. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Creates orders in `public.orders` for each item in [items] and removes
  /// checked-out rows from `public.cart_items`.
  Future<List<OrderRecord>> createOrders({
    required List<CartItem> items,
    required CourierOption courier,
    required String shippingAddress,
    OrderStatus initialStatus = OrderStatus.pending,
    double serviceFeeRate = CartPriceSummary.defaultServiceFeeRate,
    double taxRate = CartPriceSummary.defaultTaxRate,
  }) async {
    final client = _requireClient();
    final buyerId = _requireCurrentUserId(client);

    if (items.isEmpty) {
      throw const OrderFailure('Tidak ada produk yang dipilih untuk checkout.');
    }

    final trimmedAddress = shippingAddress.trim();
    if (trimmedAddress.isEmpty) {
      throw const OrderFailure('Alamat pengiriman wajib dipilih atau diisi.');
    }

    final payloads = <Map<String, dynamic>>[];
    final now = DateTime.now();

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final subtotal = item.lineTotal;
      final shippingCost = courier.cost;
      final serviceFee = (subtotal * serviceFeeRate).round();
      final taxAmount = (subtotal * taxRate).round();
      final totalAmount = subtotal + shippingCost + serviceFee + taxAmount;

      payloads.add({
        'invoice_code': _generateInvoiceCode(now, i),
        'buyer_id': buyerId,
        'seller_id': item.product.sellerId,
        'product_id': item.productId,
        'subtotal': subtotal,
        'shipping_cost': shippingCost,
        'service_fee': serviceFee,
        'tax_amount': taxAmount,
        'total_amount': totalAmount,
        'courier': courier.code,
        'shipping_address': trimmedAddress,
        'status': initialStatus.value,
      });
    }

    try {
      final inserted = await client
          .from('orders')
          .insert(payloads)
          .select(_orderSelectColumns);

      final createdOrders = (inserted as List<dynamic>)
          .map((row) => OrderRecord.fromMap(Map<String, dynamic>.from(row)))
          .toList();

      // Best-effort cleanup of checked-out cart_items rows.
      final cartItemIds = items
          .map((item) => item.id)
          .where((id) => id.isNotEmpty)
          .toList();
      if (cartItemIds.isNotEmpty) {
        try {
          await client
              .from('cart_items')
              .delete()
              .eq('user_id', buyerId)
              .inFilter('id', cartItemIds);
        } catch (_) {
          // Do not fail checkout if cart cleanup encounters a transient issue.
        }
      }

      return createdOrders;
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal menyimpan pesanan. Silakan coba beberapa saat lagi.',
      );
    }
  }

  /// Updates an existing order's status (e.g. `completed` or `cancelled`).
  Future<OrderRecord> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
  }) async {
    final client = _requireClient();
    _requireCurrentUserId(client);

    try {
      final updated = await client
          .from('orders')
          .update({'status': status.value})
          .eq('id', orderId)
          .select(_orderSelectColumns)
          .single();

      final record = OrderRecord.fromMap(Map<String, dynamic>.from(updated));
      if (status == OrderStatus.cancelled) {
        try {
          await client
              .from('chats')
              .update({'offer_status': 'rejected'})
              .eq('product_id', record.productId)
              .eq('sender_id', record.buyerId)
              .eq('offer_status', 'accepted');
        } catch (_) {}
        await WalletRepository(client: client).recordOrderRefund(
          buyerId: record.buyerId,
          invoiceCode: record.invoiceCode,
          amount: record.totalAmount,
          productTitle: record.productTitle,
        );
        await _insertNotification(
          client: client,
          userId: record.sellerId,
          title: 'Pesanan ${record.invoiceCode} Dibatalkan Pembeli',
          body: 'Pesanan "${record.productTitle}" telah dibatalkan oleh pembeli.',
          type: 'order',
          referenceId: record.id,
        );
        await _insertNotification(
          client: client,
          userId: record.buyerId,
          title: 'Pengembalian Dana ${record.invoiceCode}',
          body:
              'Dana sebesar ${formatRupiah(record.totalAmount)} telah dikembalikan ke Dompet User Anda.',
          type: 'wallet',
          referenceId: record.id,
        );
      } else if (status == OrderStatus.completed) {
        await _insertNotification(
          client: client,
          userId: record.sellerId,
          title: 'Pesanan ${record.invoiceCode} Selesai',
          body:
              'Pembeli telah menerima "${record.productTitle}". Dana penjualan masuk ke Dompet Seller.',
          type: 'wallet',
          referenceId: record.id,
        );
      }
      return record;
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memperbarui status pesanan. Silakan coba lagi.',
      );
    }
  }

  Future<void> _insertNotification({
    required SupabaseClient client,
    required String userId,
    required String title,
    required String body,
    required String type,
    String? referenceId,
  }) async {
    if (userId.isEmpty) return;
    try {
      await client.from('notifications').insert({
        'user_id': userId,
        'title': title,
        'body': body,
        'type': type,
        'reference_id': ?referenceId,
      });
    } catch (_) {
      // Non-fatal if notifications table isn't created yet.
    }
  }

  String _generateInvoiceCode(DateTime now, int index) {
    final yyyy = now.year.toString();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final randomSuffix = (_random.nextInt(900000) + 100000).toString();
    return 'INV-$yyyy$mm$dd-$randomSuffix${index + 1}';
  }

  OrderFailure _mapError(Object error, {required String fallback}) {
    if (error is OrderFailure) return error;
    if (error is SocketException) {
      return const OrderFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }
    if (error is TimeoutException) {
      return const OrderFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    }
    if (error is PostgrestException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('row-level security') ||
          lower.contains('permission denied') ||
          error.code == '42501') {
        return const OrderFailure(
          'Anda tidak memiliki izin untuk membuat atau mengubah pesanan ini.',
        );
      }
      if (lower.contains('foreign key') || error.code == '23503') {
        return const OrderFailure(
          'Produk atau akun penjual sudah tidak tersedia di server.',
        );
      }
      if (lower.contains('duplicate key') || error.code == '23505') {
        return const OrderFailure(
          'Kode invoice bentrok. Silakan coba buat pesanan sekali lagi.',
        );
      }
      return OrderFailure(fallback);
    }

    final lower = error.toString().toLowerCase();
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out')) {
      return const OrderFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }

    return OrderFailure(fallback);
  }
}
