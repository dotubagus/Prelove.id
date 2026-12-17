import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../../../core/local_db_helper.dart';
import '../models/product_draft.dart';
import '../models/seller_product.dart';
import 'seller_product_repository.dart';

/// Data biner gambar yang siap diunggah ke Supabase Storage.
class DraftImagePayload {
  const DraftImagePayload({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

/// Kontrak repository untuk Form Tambah/Edit Produk (Storage + CRUD + Draft SQLite).
abstract class SellerProductFormRepository {
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  });

  Future<SellerProduct> createProduct({
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  });

  Future<SellerProduct> updateProduct({
    required String productId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  });

  Future<ProductDraft> saveDraft(
    ProductDraft draft, {
    DraftImagePayload? webImagePayload,
  });

  Future<List<ProductDraft>> getDrafts();

  Future<void> deleteDraft(int draftId);

  Future<DraftImagePayload?> readDraftImage(ProductDraft draft);
}

/// Implementasi Supabase Storage, PostgreSQL (`products`), dan SQLite (`product_drafts`).
class SupabaseSellerProductFormRepository
    implements SellerProductFormRepository {
  SupabaseSellerProductFormRepository({this._client});

  static const String _bucketName = 'product-images';
  static const Duration _requestTimeout = Duration(seconds: 25);

  /// Fallback penyimpanan draft selama sesi Web aktif (`kIsWeb`).
  static final List<ProductDraft> _webMemoryDrafts = <ProductDraft>[];
  static final Map<int, DraftImagePayload> _webDraftImages =
      <int, DraftImagePayload>{};
  static int _webNextDraftId = 1;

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
        'Silakan masuk terlebih dahulu untuk mengunggah atau mengubah produk.',
        isAuthError: true,
      );
    }
    return user.id;
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    if (bytes.isEmpty) {
      throw const SellerRepositoryException(
        'File gambar kosong. Silakan pilih foto produk lain.',
      );
    }

    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);
    final sanitized = _sanitizeFileName(fileName);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$sellerId/${timestamp}_$sanitized';

    try {
      await client.storage
          .from(_bucketName)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: true,
            ),
          )
          .timeout(_requestTimeout);

      return client.storage.from(_bucketName).getPublicUrl(storagePath);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Koneksi terputus atau waktu unggah foto habis.',
        isNetworkError: true,
      );
    } on StorageException catch (e) {
      if (_isStorageNetworkError(e)) {
        throw const SellerRepositoryException(
          'Gagal mengunggah foto karena gangguan jaringan.',
          isNetworkError: true,
        );
      }
      throw SellerRepositoryException(_mapStorageMessage(e));
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi login tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Tidak dapat terhubung ke server saat mengunggah foto.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Gagal mengunggah foto produk ke penyimpanan.',
      );
    }
  }

  @override
  Future<SellerProduct> createProduct({
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  }) async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    final normalizedDesc = description?.trim();
    final payload = <String, dynamic>{
      'seller_id': sellerId,
      'title': title.trim(),
      'description': (normalizedDesc != null && normalizedDesc.isNotEmpty)
          ? normalizedDesc
          : null,
      'category': category.trim(),
      'condition': condition.trim(),
      'price': price,
      'is_negotiable': isNegotiable,
      'city': city.trim(),
      'image_url': imageUrl,
      'stock': stock,
      'status': SellerProductStatus.active.value,
    };

    try {
      final inserted = await client
          .from('products')
          .insert(payload)
          .select()
          .single()
          .timeout(_requestTimeout);
      return SellerProduct.fromMap(inserted);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat menyimpan produk.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal menyimpan produk baru.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi login tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Koneksi internet terputus saat menyimpan produk.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Terjadi kesalahan saat menyimpan produk ke Supabase.',
      );
    }
  }

  @override
  Future<SellerProduct> updateProduct({
    required String productId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  }) async {
    final client = _resolveClient();
    final sellerId = _requireCurrentSellerId(client);

    final normalizedDesc = description?.trim();
    final payload = <String, dynamic>{
      'title': title.trim(),
      'description': (normalizedDesc != null && normalizedDesc.isNotEmpty)
          ? normalizedDesc
          : null,
      'category': category.trim(),
      'condition': condition.trim(),
      'price': price,
      'is_negotiable': isNegotiable,
      'city': city.trim(),
      'stock': stock,
      'image_url': ?imageUrl,
    };

    try {
      final updated = await client
          .from('products')
          .update(payload)
          .eq('id', productId)
          .eq('seller_id', sellerId)
          .select()
          .maybeSingle()
          .timeout(_requestTimeout);

      if (updated == null) {
        throw const SellerRepositoryException(
          'Produk tidak ditemukan atau Anda tidak memiliki akses untuk mengubahnya.',
        );
      }
      return SellerProduct.fromMap(updated);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat memperbarui produk.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memperbarui produk.'),
        isNetworkError: _isLikelyNetworkError(e),
      );
    } on AuthException catch (e) {
      throw SellerRepositoryException(
        'Sesi login tidak valid: ${e.message}',
        isAuthError: true,
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      if (_isLikelyNetworkError(e)) {
        throw const SellerRepositoryException(
          'Koneksi internet terputus saat memperbarui produk.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Terjadi kesalahan saat memperbarui produk.',
      );
    }
  }

  @override
  Future<ProductDraft> saveDraft(
    ProductDraft draft, {
    DraftImagePayload? webImagePayload,
  }) async {
    if (kIsWeb) {
      final id = draft.id ?? _webNextDraftId++;
      final saved = draft.copyWith(id: id);
      _webMemoryDrafts.removeWhere((item) => item.id == id);
      _webMemoryDrafts.insert(0, saved);
      if (webImagePayload != null) {
        _webDraftImages[id] = webImagePayload;
      }
      return saved;
    }

    try {
      final db = await LocalDbHelper.instance.database;
      if (draft.id != null) {
        await db.update(
          'product_drafts',
          draft.toSqliteMap(),
          where: 'id = ?',
          whereArgs: <Object?>[draft.id],
        );
        return draft;
      }

      final insertedId = await db.insert(
        'product_drafts',
        draft.toSqliteMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return draft.copyWith(id: insertedId);
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal menyimpan draft produk ke penyimpanan lokal.',
      );
    }
  }

  @override
  Future<List<ProductDraft>> getDrafts() async {
    if (kIsWeb) {
      return List<ProductDraft>.unmodifiable(_webMemoryDrafts);
    }

    try {
      final db = await LocalDbHelper.instance.database;
      final rows = await db.query(
        'product_drafts',
        orderBy: 'created_at DESC, id DESC',
      );
      return rows.map(ProductDraft.fromMap).toList();
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal membaca daftar draft produk lokal.',
      );
    }
  }

  @override
  Future<void> deleteDraft(int draftId) async {
    if (kIsWeb) {
      _webMemoryDrafts.removeWhere((item) => item.id == draftId);
      _webDraftImages.remove(draftId);
      return;
    }

    try {
      final db = await LocalDbHelper.instance.database;
      await db.delete(
        'product_drafts',
        where: 'id = ?',
        whereArgs: <Object?>[draftId],
      );
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal menghapus draft produk lokal.',
      );
    }
  }

  @override
  Future<DraftImagePayload?> readDraftImage(ProductDraft draft) async {
    if (kIsWeb && draft.id != null && _webDraftImages.containsKey(draft.id)) {
      return _webDraftImages[draft.id];
    }

    final path = draft.localImagePath?.trim();
    if (path == null || path.isEmpty) {
      return null;
    }

    try {
      final xFile = XFile(path);
      final bytes = await xFile.readAsBytes();
      if (bytes.isEmpty) {
        throw const SellerRepositoryException(
          'Foto draft tidak ditemukan atau kosong. Silakan pilih foto ulang.',
        );
      }
      final fileName = xFile.name.isNotEmpty ? xFile.name : _extractName(path);
      return DraftImagePayload(
        bytes: bytes,
        fileName: fileName,
        contentType: inferImageContentType(fileName),
      );
    } catch (e) {
      if (e is SellerRepositoryException) rethrow;
      throw const SellerRepositoryException(
        'Foto draft tidak dapat dibaca dari perangkat. Silakan edit dan pilih foto ulang.',
      );
    }
  }

  static String inferImageContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
      return 'image/heic';
    }
    return 'image/jpeg';
  }

  String _sanitizeFileName(String raw) {
    final base = _extractName(raw).trim();
    final cleaned = base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (cleaned.isEmpty || cleaned == '_' || cleaned == '.') {
      return 'product.jpg';
    }
    return cleaned;
  }

  String _extractName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  String _mapPostgrestMessage(PostgrestException e, String fallback) {
    final msg = e.message.toLowerCase();
    if (e.code == '42501' ||
        msg.contains('row-level security') ||
        msg.contains('permission denied')) {
      return 'Akses ditolak oleh kebijakan keamanan (RLS). Anda hanya dapat mengelola produk milik toko Anda.';
    }
    if (e.code == '23514' || msg.contains('check constraint')) {
      return 'Data produk tidak memenuhi ketentuan database (periksa harga, stok, atau status).';
    }
    return '$fallback (${e.message})';
  }

  String _mapStorageMessage(StorageException e) {
    final msg = e.message.toLowerCase();
    if (e.statusCode == '401' || e.statusCode == '403' || msg.contains('row-level security')) {
      return 'Anda tidak memiliki izin mengunggah foto ke bucket product-images.';
    }
    if (e.statusCode == '413' || msg.contains('payload too large')) {
      return 'Ukuran foto terlalu besar. Pilih foto yang lebih kecil.';
    }
    if (msg.contains('bucket') && msg.contains('not found')) {
      return 'Bucket penyimpanan product-images tidak ditemukan di Supabase.';
    }
    return 'Gagal mengunggah foto produk (${e.message}).';
  }

  bool _isStorageNetworkError(StorageException e) {
    final code = e.statusCode?.trim();
    if (code == null || code.isEmpty || code == '0' || code == '502' || code == '503' || code == '504') {
      return true;
    }
    return _isLikelyNetworkError(e.message);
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
      'no address associated',
      'errno = ',
    ];
    return indicators.any(text.contains);
  }
}
