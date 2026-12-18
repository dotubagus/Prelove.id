import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../../../core/local_db_helper.dart';
import '../models/seller_verification.dart';
import 'seller_product_repository.dart';

/// Kontrak repository untuk Screen 14: Verifikasi Seller.
abstract class SellerVerificationRepository {
  Future<SellerVerificationProfile> fetchSellerProfileStatus();

  Future<SellerVerificationRequest?> loadVerificationRequest(String userId);

  Future<SellerVerificationRequest> submitVerificationRequest(
    SellerVerificationRequest request, {
    Uint8List? webIdCardBytes,
    Uint8List? webSelfieBytes,
  });

  Future<void> cancelVerificationRequest(String userId);

  Future<Uint8List?> readLocalImage(
    String path, {
    String? webUserId,
    bool isIdCard = true,
  });
}

/// Implementasi read-only `public.profiles` (`is_verified`) + lazy SQLite
/// `seller_verification_requests` (dengan fallback in-memory pada Web).
class SupabaseSellerVerificationRepository
    implements SellerVerificationRepository {
  SupabaseSellerVerificationRepository({this._client});

  static const Duration _requestTimeout = Duration(seconds: 25);
  static const String _requestsTable = 'seller_verification_requests';

  /// Fallback in-memory untuk sesi Web aktif (`kIsWeb`).
  static final Map<String, SellerVerificationRequest> _webRequests =
      <String, SellerVerificationRequest>{};
  static final Map<String, Uint8List> _webIdCardBytes = <String, Uint8List>{};
  static final Map<String, Uint8List> _webSelfieBytes = <String, Uint8List>{};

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

  User _requireCurrentUser(SupabaseClient client) {
    final user = client.auth.currentUser;
    if (user == null) {
      throw const SellerRepositoryException(
        'Silakan masuk terlebih dahulu untuk mengakses Verifikasi Seller.',
        isAuthError: true,
      );
    }
    return user;
  }

  @override
  Future<SellerVerificationProfile> fetchSellerProfileStatus() async {
    final client = _resolveClient();
    final user = _requireCurrentUser(client);

    try {
      Map<String, dynamic>? row;
      try {
        row = await client
            .from('profiles')
            .select(
              'id, full_name, phone, city, address, role, is_verified, seller_verification_status',
            )
            .eq('id', user.id)
            .maybeSingle()
            .timeout(_requestTimeout);
      } on PostgrestException {
        row = await client
            .from('profiles')
            .select('id, full_name, phone, city, address, role, is_verified')
            .eq('id', user.id)
            .maybeSingle()
            .timeout(_requestTimeout);
      }

      if (row == null) {
        return SellerVerificationProfile(
          id: user.id,
          fullName: (user.userMetadata?['full_name'] ?? '').toString(),
          role: 'user',
          isVerified: false,
        );
      }

      return SellerVerificationProfile.fromMap(row);
    } on TimeoutException {
      throw const SellerRepositoryException(
        'Waktu koneksi habis saat memeriksa status verifikasi akun.',
        isNetworkError: true,
      );
    } on PostgrestException catch (e) {
      throw SellerRepositoryException(
        _mapPostgrestMessage(e, 'Gagal memuat status verifikasi dari profil.'),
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
          'Koneksi internet bermasalah saat memuat status verifikasi.',
          isNetworkError: true,
        );
      }
      throw const SellerRepositoryException(
        'Terjadi kesalahan saat memuat profil verifikasi seller.',
      );
    }
  }

  @override
  Future<SellerVerificationRequest?> loadVerificationRequest(
    String userId,
  ) async {
    if (kIsWeb) {
      return _webRequests[userId];
    }

    try {
      final db = await _ensureRequestsTable();
      final rows = await db.query(
        _requestsTable,
        where: 'user_id = ?',
        whereArgs: <Object?>[userId],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return SellerVerificationRequest.fromMap(rows.first);
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal membaca data pengajuan verifikasi lokal.',
      );
    }
  }

  @override
  Future<SellerVerificationRequest> submitVerificationRequest(
    SellerVerificationRequest request, {
    Uint8List? webIdCardBytes,
    Uint8List? webSelfieBytes,
  }) async {
    if (kIsWeb) {
      _webRequests[request.userId] = request;
      if (webIdCardBytes != null) {
        _webIdCardBytes[request.userId] = webIdCardBytes;
      }
      if (webSelfieBytes != null) {
        _webSelfieBytes[request.userId] = webSelfieBytes;
      }
      await _syncProfileVerificationSubmission(
        request,
        ktpBytes: webIdCardBytes,
        selfieBytes: webSelfieBytes,
      );
      return request;
    }

    try {
      final db = await _ensureRequestsTable();
      await db.insert(
        _requestsTable,
        request.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      Uint8List? ktpBytes = webIdCardBytes;
      if (ktpBytes == null && request.hasIdCardPath) {
        ktpBytes = await XFile(request.idCardImagePath!).readAsBytes();
      }
      Uint8List? selfieBytes = webSelfieBytes;
      if (selfieBytes == null && request.hasSelfiePath) {
        selfieBytes = await XFile(request.selfieImagePath!).readAsBytes();
      }
      await _syncProfileVerificationSubmission(
        request,
        ktpBytes: ktpBytes,
        selfieBytes: selfieBytes,
      );
      return request;
    } on SellerRepositoryException {
      rethrow;
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal menyimpan pengajuan verifikasi ke penyimpanan lokal.',
      );
    }
  }

  @override
  Future<void> cancelVerificationRequest(String userId) async {
    if (kIsWeb) {
      _webRequests.remove(userId);
      _webIdCardBytes.remove(userId);
      _webSelfieBytes.remove(userId);
      await _syncProfileVerificationStatus(userId, 'none');
      return;
    }

    try {
      final db = await _ensureRequestsTable();
      await db.delete(
        _requestsTable,
        where: 'user_id = ?',
        whereArgs: <Object?>[userId],
      );
      await _syncProfileVerificationStatus(userId, 'none');
    } catch (_) {
      throw const SellerRepositoryException(
        'Gagal membatalkan pengajuan verifikasi lokal.',
      );
    }
  }

  @override
  Future<Uint8List?> readLocalImage(
    String path, {
    String? webUserId,
    bool isIdCard = true,
  }) async {
    if (kIsWeb && webUserId != null) {
      final cached =
          isIdCard ? _webIdCardBytes[webUserId] : _webSelfieBytes[webUserId];
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
    }

    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;

    try {
      final bytes = await XFile(trimmed).readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncProfileVerificationSubmission(
    SellerVerificationRequest request, {
    Uint8List? ktpBytes,
    Uint8List? selfieBytes,
  }) async {
    try {
      final client = _resolveClient();
      String? ktpUrl;
      final ts = DateTime.now().millisecondsSinceEpoch;

      if (ktpBytes != null && ktpBytes.isNotEmpty) {
        try {
          final ktpPath = 'verifications/${request.userId}/ktp_$ts.jpg';
          await client.storage.from('product-images').uploadBinary(
                ktpPath,
                ktpBytes,
                fileOptions: const FileOptions(
                  upsert: true,
                  contentType: 'image/jpeg',
                ),
              );
          ktpUrl = client.storage.from('product-images').getPublicUrl(ktpPath);
        } catch (_) {
          // Abaikan jika upload foto KTP gagal agar nama toko & NPWP tetap tersimpan.
        }
      }

      if (selfieBytes != null && selfieBytes.isNotEmpty) {
        try {
          final selfiePath = 'verifications/${request.userId}/selfie_$ts.jpg';
          await client.storage.from('product-images').uploadBinary(
                selfiePath,
                selfieBytes,
                fileOptions: const FileOptions(
                  upsert: true,
                  contentType: 'image/jpeg',
                ),
              );
        } catch (_) {
          // Abaikan jika upload selfie gagal.
        }
      }

      try {
        await client.from('profiles').update({
          'seller_verification_status': 'pending',
          'seller_store_name': request.storeName,
          'seller_npwp_nik': request.maskedNik,
          'seller_ktp_url': ?ktpUrl,
        }).eq('id', request.userId);
      } on PostgrestException catch (error) {
        throw SellerRepositoryException(
          'Gagal sinkronisasi data verifikasi ke Supabase (${error.message}). Pastikan kolom seller_store_name, seller_npwp_nik, dan seller_ktp_url sudah ada di tabel profiles.',
        );
      }
    } on SellerRepositoryException {
      rethrow;
    } catch (_) {
      await _syncProfileVerificationStatus(request.userId, 'pending');
    }
  }

  Future<void> _syncProfileVerificationStatus(
    String userId,
    String status,
  ) async {
    try {
      final client = _resolveClient();
      await client.from('profiles').update({
        'seller_verification_status': status,
      }).eq('id', userId);
    } catch (_) {
      // Abaikan jika kolom belum ada atau sedang offline.
    }
  }

  Future<Database> _ensureRequestsTable() async {
    final db = await LocalDbHelper.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_requestsTable (
        user_id TEXT PRIMARY KEY,
        store_name TEXT NOT NULL,
        full_name_on_id TEXT NOT NULL,
        masked_nik TEXT NOT NULL,
        phone TEXT NOT NULL,
        city TEXT NOT NULL,
        address TEXT NOT NULL,
        id_card_image_path TEXT,
        selfie_image_path TEXT,
        status TEXT NOT NULL,
        review_note TEXT,
        submitted_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    return db;
  }

  String _mapPostgrestMessage(PostgrestException e, String fallback) {
    final msg = e.message.toLowerCase();
    if (e.code == '42501' ||
        msg.contains('row-level security') ||
        msg.contains('permission denied')) {
      return 'Akses ditolak oleh kebijakan keamanan (RLS) saat membaca profil verifikasi.';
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
