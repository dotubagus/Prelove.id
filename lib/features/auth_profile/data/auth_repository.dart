import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';

/// Exception representing a user-friendly authentication failure.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository handling authentication operations via Supabase Auth.
class AuthRepository {
  AuthRepository({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!EnvConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

  bool get hasActiveSession => _client?.auth.currentSession != null;

  User? get currentUser => _client?.auth.currentUser;

  /// Signs in a user using email and password.
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Gagal masuk ke akun. Silakan coba lagi.');
      }
      return user;
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_mapAuthExceptionMessage(e.message));
    } on SocketException {
      throw const AuthFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    } catch (e) {
      if (_looksLikeNetworkError(e.toString())) {
        throw const AuthFailure(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        );
      }
      throw const AuthFailure(
        'Terjadi kesalahan saat masuk. Silakan coba beberapa saat lagi.',
      );
    }
  }

  String _mapAuthExceptionMessage(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Email atau password salah. Periksa kembali data Anda.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email Anda belum dikonfirmasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('too many requests') || lower.contains('rate limit')) {
      return 'Terlalu banyak percobaan login. Silakan tunggu beberapa saat.';
    }
    if (_looksLikeNetworkError(lower)) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }
    return 'Tidak dapat masuk saat ini. Silakan coba lagi.';
  }

  bool _looksLikeNetworkError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out');
  }
}
