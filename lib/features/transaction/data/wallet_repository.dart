import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/chat_models.dart';
import '../models/wallet_models.dart';

/// User-friendly failure for wallet balance and mutation operations.
class WalletFailure implements Exception {
  const WalletFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository aggregating Supabase `public.orders` revenue/purchase mutations
/// with local SQLite Top-Up & Withdrawal mutations for Screen 13 (T13).
class WalletRepository {
  WalletRepository({SupabaseClient? client}) : _injectedClient = client;

  static const int minTransactionAmount = 10000;
  static const String _localDbName = 'prelove_wallet_local.db';
  static const String _localTable = 'wallet_local_mutations';

  static const String _orderColumns =
      'id, invoice_code, buyer_id, seller_id, subtotal, total_amount, '
      'status, created_at, products(title)';

  final SupabaseClient? _injectedClient;
  final Random _random = Random();
  final Map<String, List<WalletMutation>> _memoryFallbackStore = {};

  Database? _localDb;
  bool _sqliteUnavailable = false;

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
      throw const WalletFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }
    return client;
  }

  String _requireCurrentUserId(SupabaseClient client) {
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const WalletFailure(
        'Sesi login tidak ditemukan. Silakan masuk kembali terlebih dahulu.',
      );
    }
    return userId;
  }

  /// Fetches wallet balance summary and incoming/outgoing mutations from
  /// Supabase `public.orders` combined with local Top-Up / Withdrawal records.
  Future<WalletSummary> fetchWalletSummary() async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final rows = await client
          .from('orders')
          .select(_orderColumns)
          .or('buyer_id.eq.$userId,seller_id.eq.$userId')
          .neq('status', 'cancelled')
          .order('created_at', ascending: false);

      final orderMutations = <WalletMutation>[];
      for (final item in rows as List<dynamic>) {
        final mutation = WalletMutation.fromOrderMap(
          Map<String, dynamic>.from(item),
          currentUserId: userId,
        );
        if (mutation != null) {
          orderMutations.add(mutation);
        }
      }

      final localMutations = await _fetchLocalMutations(userId);
      return WalletSummary.fromMutations([
        ...orderMutations,
        ...localMutations,
      ]);
    } catch (e) {
      throw _mapError(
        e,
        fallback:
            'Gagal memuat saldo & mutasi dompet. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Records a new Top-Up Saldo credit mutation.
  Future<WalletMutation> recordTopUp({
    required int amount,
    required String paymentMethod,
    String? note,
  }) async {
    if (amount < minTransactionAmount) {
      throw WalletFailure(
        'Nominal top-up minimal ${formatRupiah(minTransactionAmount)}.',
      );
    }

    final userId = _resolveActionUserId();
    final now = DateTime.now();
    final trimmedNote = note?.trim() ?? '';
    final subtitle = trimmedNote.isNotEmpty
        ? 'Via $paymentMethod • $trimmedNote'
        : 'Top-up saldo via $paymentMethod';

    final mutation = WalletMutation(
      id: 'topup-${now.microsecondsSinceEpoch}',
      title: 'Top-Up Saldo',
      subtitle: subtitle,
      referenceCode: _generateRef('TOPUP', now),
      amount: amount,
      type: WalletMutationType.credit,
      category: WalletMutationCategory.topUp,
      statusLabel: 'Berhasil',
      createdAt: now,
    );

    await _saveLocalMutation(userId: userId, mutation: mutation);
    return mutation;
  }

  /// Records a new Tarik Saldo debit mutation after validating balance & fields.
  Future<WalletMutation> recordWithdrawal({
    required int amount,
    required int currentActiveBalance,
    required String bankName,
    required String accountNumber,
    required String accountHolder,
  }) async {
    if (amount < minTransactionAmount) {
      throw WalletFailure(
        'Nominal penarikan minimal ${formatRupiah(minTransactionAmount)}.',
      );
    }
    if (amount > currentActiveBalance) {
      throw const WalletFailure(
        'Saldo aktif tidak mencukupi untuk penarikan ini.',
      );
    }
    if (accountNumber.trim().length < 5) {
      throw const WalletFailure('Nomor rekening / e-wallet tidak valid.');
    }
    if (accountHolder.trim().isEmpty) {
      throw const WalletFailure('Nama pemilik rekening wajib diisi.');
    }

    final userId = _resolveActionUserId();
    final now = DateTime.now();
    final maskedAccount = _maskAccountNumber(accountNumber.trim());

    final mutation = WalletMutation(
      id: 'wd-${now.microsecondsSinceEpoch}',
      title: 'Tarik Saldo ke $bankName',
      subtitle: '${accountHolder.trim()} ($maskedAccount)',
      referenceCode: _generateRef('WD', now),
      amount: amount,
      type: WalletMutationType.debit,
      category: WalletMutationCategory.withdrawal,
      statusLabel: 'Diproses',
      createdAt: now,
    );

    await _saveLocalMutation(userId: userId, mutation: mutation);
    return mutation;
  }

  String _resolveActionUserId() {
    final client = _requireClient();
    return _requireCurrentUserId(client);
  }

  Future<Database?> _getLocalDatabase() async {
    if (_sqliteUnavailable) return null;
    if (_localDb != null) return _localDb;

    try {
      final dbPath = await getDatabasesPath();
      final fullPath = p.join(dbPath, _localDbName);
      _localDb = await openDatabase(
        fullPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_localTable (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              title TEXT NOT NULL,
              subtitle TEXT NOT NULL,
              reference_code TEXT NOT NULL,
              amount INTEGER NOT NULL,
              type TEXT NOT NULL,
              category TEXT NOT NULL,
              status_label TEXT NOT NULL,
              is_pending INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL
            )
          ''');
        },
      );
      return _localDb;
    } on MissingPluginException {
      _sqliteUnavailable = true;
      return null;
    } catch (_) {
      _sqliteUnavailable = true;
      return null;
    }
  }

  Future<List<WalletMutation>> _fetchLocalMutations(String userId) async {
    final db = await _getLocalDatabase();
    if (db == null) {
      return List<WalletMutation>.from(_memoryFallbackStore[userId] ?? const []);
    }

    try {
      final rows = await db.query(
        _localTable,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );
      return rows.map(WalletMutation.fromLocalMap).toList();
    } catch (_) {
      return List<WalletMutation>.from(_memoryFallbackStore[userId] ?? const []);
    }
  }

  Future<void> _saveLocalMutation({
    required String userId,
    required WalletMutation mutation,
  }) async {
    final db = await _getLocalDatabase();
    if (db == null) {
      _memoryFallbackStore.putIfAbsent(userId, () => []).insert(0, mutation);
      return;
    }

    try {
      await db.insert(
        _localTable,
        mutation.toLocalMap(userId: userId),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
      _memoryFallbackStore.putIfAbsent(userId, () => []).insert(0, mutation);
    }
  }

  String _generateRef(String prefix, DateTime now) {
    final yyyy = now.year.toString();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final suffix = (_random.nextInt(900000) + 100000).toString();
    return '$prefix-$yyyy$mm$dd-$suffix';
  }

  String _maskAccountNumber(String raw) {
    if (raw.length <= 4) return raw;
    final tail = raw.substring(raw.length - 4);
    return '••••$tail';
  }

  WalletFailure _mapError(Object error, {required String fallback}) {
    if (error is WalletFailure) return error;
    if (error is SocketException) {
      return const WalletFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }
    if (error is TimeoutException) {
      return const WalletFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    }
    if (error is PostgrestException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('row-level security') ||
          lower.contains('permission denied') ||
          error.code == '42501') {
        return const WalletFailure(
          'Anda tidak memiliki izin untuk mengakses data mutasi saldo ini.',
        );
      }
      return WalletFailure(fallback);
    }

    final lower = error.toString().toLowerCase();
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out')) {
      return const WalletFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }

    return WalletFailure(fallback);
  }
}
