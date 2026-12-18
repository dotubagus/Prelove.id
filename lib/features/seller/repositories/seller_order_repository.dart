import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../../../core/local_db_helper.dart';
import '../../transaction/data/wallet_repository.dart';
import '../../transaction/models/chat_models.dart';
import '../models/seller_order.dart';
import '../models/store_settings.dart';
import 'seller_product_repository.dart';

/// Kontrak repository untuk Pesanan Masuk (`orders`) dan Pengaturan Toko lokal.
abstract class SellerOrderRepository {
  Future<List<SellerOrder>> fetchIncomingOrders();

  Future<SellerOrder> markOrderAsPacked(String orderId);

  Future<SellerOrder> submitTrackingAndShip({
    required String orderId,
    required String trackingNumber,
  });

  Future<SellerOrder> cancelOrder(SellerOrder order);

  Future<SellerStoreSettings> loadStoreSettings();

  Future<SellerStoreSettings> saveStoreSettings(SellerStoreSettings settings);
}

/// Implementasi Supabase (`public.orders`) + SQLite lazy table (`seller_store_settings`).
class SupabaseSellerOrderRepository implements SellerOrderRepository {
  SupabaseSellerOrderRepository({this._client});

  static const Duration _requestTimeout = Duration(seconds: 25);
  static const String _settingsTable = 'seller_store_settings';

  /// Fallback penyimpanan pengaturan toko selama sesi Web aktif (`kIsWeb`).
  static final Map<String, SellerStoreSettings> _webSettingsStore =
      <String, SellerStoreSettings>{};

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
        'Silakan masuk terlebih dahulu untuk mengelola pesanan toko.',
        isAuthError: true,
      );
    }
    return user.id;
  }

  /// Key penyimpanan lokal pengaturan toko per seller (aman walau sesi belum tersedia).
  String _resolveLocalSettingsKey() {
    if (_client != null) {
      return _client.auth.currentUser?.id ?? 'default_seller';
    }
    if (!EnvConfig.isConfigured) return 'default_seller';
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? 'default_seller';
    } catch (_) {
      return 'default_seller';
    }
  }

  @override
  Future<List<SellerOrder>> fetchIncomingOrders() async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final rows = await client
          .from('orders')
          .select(
            '*, products(title, image_url), buyer:profiles!orders_buyer_id_fkey(full_name)',
          )
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false)
          .timeout(_requestTimeout);

      return rows.map((row) => SellerOrder.fromMap(row)).toList();
    } on PostgrestException catch (e) {
      if (_isRelationshipError(e)) {
        return _fetchIncomingOrdersWithFallbackLookup(client, sellerId);
      }
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memuat pesanan masuk.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat memuat pesanan masuk.',
        isNetworkError: true,
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Koneksi internet bermasalah saat memuat pesanan masuk.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Terjadi kesalahan saat memuat pesanan masuk.',
      );
    }
  }

  Future<List<SellerOrder>> _fetchIncomingOrdersWithFallbackLookup(
    SupabaseClient client,
    String sellerId,
  ) async {
    try {
      final orderRows = await client
          .from('orders')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false)
          .timeout(_requestTimeout);

      if (orderRows.isEmpty) return const <SellerOrder>[];

      final productIds = orderRows
          .map((row) => row['product_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final buyerIds = orderRows
          .map((row) => row['buyer_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      final productMap = <String, Map<String, dynamic>>{};
      if (productIds.isNotEmpty) {
        try {
          final productRows = await client
              .from('products')
              .select('id, title, image_url')
              .inFilter('id', productIds)
              .timeout(_requestTimeout);
          for (final item in productRows) {
            final id = item['id']?.toString() ?? '';
            if (id.isNotEmpty) productMap[id] = item;
          }
        } catch (_) {
          // Tetap tampilkan pesanan walau lookup produk gagal.
        }
      }

      final buyerMap = <String, String>{};
      if (buyerIds.isNotEmpty) {
        try {
          final profileRows = await client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', buyerIds)
              .timeout(_requestTimeout);
          for (final item in profileRows) {
            final id = item['id']?.toString() ?? '';
            final name = item['full_name']?.toString() ?? '';
            if (id.isNotEmpty && name.isNotEmpty) buyerMap[id] = name;
          }
        } catch (_) {
          // Tetap tampilkan pesanan dengan nama fallback jika lookup profil gagal.
        }
      }

      return orderRows.map((row) {
        final productInfo = productMap[row['product_id']?.toString() ?? ''];
        final buyerName = buyerMap[row['buyer_id']?.toString() ?? ''];
        return SellerOrder.fromMap(
          row,
          fallbackProductTitle: productInfo?['title']?.toString(),
          fallbackProductImageUrl: productInfo?['image_url']?.toString(),
          fallbackBuyerName: buyerName,
        );
      }).toList();
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat memuat pesanan masuk.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memuat pesanan masuk.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    }
  }

  @override
  Future<SellerOrder> markOrderAsPacked(String orderId) async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final updated = await client
          .from('orders')
          .update({'status': SellerOrderStatus.packed.value})
          .eq('id', orderId)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle()
          .timeout(_requestTimeout);

      if (updated == null) {
        throw const SellerRepositoryException(
          'Pesanan tidak ditemukan atau Anda tidak memiliki akses untuk mengubahnya.',
        );
      }

      return SellerOrder.fromMap(updated);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat memperbarui status pesanan.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal mengubah status ke Dikemas.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Gangguan koneksi saat memperbarui status pesanan.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Gagal memperbarui status pesanan.',
      );
    }
  }

  @override
  Future<SellerOrder> cancelOrder(SellerOrder order) async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final updated = await client
          .from('orders')
          .update({'status': SellerOrderStatus.cancelled.value})
          .eq('id', order.id)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle()
          .timeout(_requestTimeout);

      if (updated == null) {
        throw const SellerRepositoryException(
          'Pesanan tidak ditemukan atau Anda tidak memiliki akses untuk membatalkannya.',
        );
      }

      try {
        await client
            .from('chats')
            .update({'offer_status': 'rejected'})
            .eq('product_id', order.productId)
            .eq('sender_id', order.buyerId)
            .eq('offer_status', 'accepted');
      } catch (_) {}

      await WalletRepository(client: client).recordOrderRefund(
        buyerId: order.buyerId,
        invoiceCode: order.invoiceCode,
        amount: order.totalAmount,
        productTitle: order.displayProductTitle,
      );

      if (order.buyerId.isNotEmpty) {
        try {
          await client.from('notifications').insert({
            'user_id': order.buyerId,
            'title': 'Pesanan ${order.invoiceCode} Dibatalkan Penjual',
            'body':
                'Pesanan "${order.displayProductTitle}" dibatalkan penjual. Dana ${formatRupiah(order.totalAmount)} dikembalikan ke Dompet User.',
            'type': 'wallet',
            'reference_id': order.id,
          });
        } catch (_) {}
      }

      return SellerOrder.fromMap(updated);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat membatalkan pesanan.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal membatalkan pesanan.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Gangguan koneksi saat membatalkan pesanan.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException('Gagal membatalkan pesanan.');
    }
  }

  @override
  Future<SellerOrder> submitTrackingAndShip({
    required String orderId,
    required String trackingNumber,
  }) async {
    final trimmedResi = trackingNumber.trim();
    if (trimmedResi.length < 5) {
      throw const SellerRepositoryException(
        'Nomor resi wajib diisi minimal 5 karakter.',
      );
    }

    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    try {
      final updated = await client
          .from('orders')
          .update({
            'tracking_number': trimmedResi,
            'status': SellerOrderStatus.shipped.value,
          })
          .eq('id', orderId)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle()
          .timeout(_requestTimeout);

      if (updated == null) {
        throw const SellerRepositoryException(
          'Pesanan tidak ditemukan atau Anda tidak berhak memperbarui resi pesanan ini.',
        );
      }

      return SellerOrder.fromMap(updated);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat mengirim nomor resi.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal menyimpan nomor resi pengiriman.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Gangguan koneksi saat menyimpan nomor resi.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Gagal menyimpan nomor resi pengiriman.',
      );
    }
  }

  @override
  Future<SellerStoreSettings> loadStoreSettings() async {
    final key = _resolveLocalSettingsKey();

    if (kIsWeb) {
      return _webSettingsStore[key] ?? SellerStoreSettings.defaults();
    }

    try {
      final db = await _ensureSettingsTable();
      final rows = await db.query(
        _settingsTable,
        where: 'seller_id = ?',
        whereArgs: <Object?>[key],
        limit: 1,
      );

      if (rows.isEmpty) {
        return SellerStoreSettings.defaults();
      }

      final row = rows.first;
      final rawCouriers = row['active_couriers']?.toString() ?? '{}';
      final decoded = jsonDecode(rawCouriers);
      final courierMap = <String, bool>{};
      if (decoded is Map) {
        for (final courier in availableStoreCouriers) {
          courierMap[courier] = decoded[courier] == true;
        }
      }

      return SellerStoreSettings(
        activeCouriers: courierMap.isEmpty
            ? SellerStoreSettings.defaults().activeCouriers
            : courierMap,
        isVacationMode: row['is_vacation_mode'] == 1,
        vacationNote: row['vacation_note']?.toString() ?? '',
      );
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal membaca pengaturan kurir dan toko dari penyimpanan lokal.',
      );
    }
  }

  @override
  Future<SellerStoreSettings> saveStoreSettings(
    SellerStoreSettings settings,
  ) async {
    if (settings.activeCourierCount == 0) {
      throw const SellerRepositoryException(
        'Minimal 1 kurir toko harus tetap aktif.',
      );
    }

    final key = _resolveLocalSettingsKey();
    final sanitized = settings.copyWith(
      vacationNote: settings.vacationNote.trim(),
    );

    if (kIsWeb) {
      _webSettingsStore[key] = sanitized;
      return sanitized;
    }

    try {
      final db = await _ensureSettingsTable();
      await db.insert(
        _settingsTable,
        <String, dynamic>{
          'seller_id': key,
          'active_couriers': jsonEncode(sanitized.activeCouriers),
          'is_vacation_mode': sanitized.isVacationMode ? 1 : 0,
          'vacation_note': sanitized.vacationNote,
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return sanitized;
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal menyimpan pengaturan kurir dan toko ke penyimpanan lokal.',
      );
    }
  }

  Future<Database> _ensureSettingsTable() async {
    final db = await LocalDbHelper.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_settingsTable (
        seller_id TEXT PRIMARY KEY,
        active_couriers TEXT NOT NULL,
        is_vacation_mode INTEGER NOT NULL DEFAULT 0,
        vacation_note TEXT,
        updated_at TEXT NOT NULL
      )
    ''');
    return db;
  }

  bool _isRelationshipError(PostgrestException e) {
    final msg = e.message.toLowerCase();
    return e.code == 'PGRST200' ||
        e.code == 'PGRST201' ||
        msg.contains('relationship') ||
        msg.contains('more than one') ||
        msg.contains('could not find');
  }

  String _mapPostgrestMessage(PostgrestException e, String fallback) {
    final msg = e.message.toLowerCase();
    if (e.code == '42501' ||
        msg.contains('row-level security') ||
        msg.contains('permission denied')) {
      return 'Akses ditolak oleh kebijakan keamanan (RLS). Anda hanya dapat mengelola pesanan toko Anda.';
    }
    return '$fallback (${e.message})';
  }

  bool _isLikelyNetworkError(Object error) {
    if (error is TimeoutException) return true;
    final text = error.toString().toLowerCase();
    const indicators = <String>[
      'socketexception',
      'clientexception',
      'failed host lookup',
      'network is unreachable',
      'connection refused',
      'connection reset',
      'connection closed',
      'connection timed out',
      'timed out',
      'handshakeexception',
      'xmlhttprequest',
      'failed to fetch',
      'network error',
      'errno = ',
    ];
    return indicators.any(text.contains);
  }
}
