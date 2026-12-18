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

  /// Signs out the currently authenticated user.
  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    await client.auth.signOut();
  }

  /// Updates the current user's password via Supabase Auth.
  Future<void> updatePassword(String newPassword) {
    return _runAuthOperation((client) async {
      await client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    });
  }

  /// Signs in a user using email and password.
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _runAuthOperation((client) async {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Gagal masuk ke akun. Silakan coba lagi.');
      }

      try {
        final profile = await client
            .from('profiles')
            .select('is_blocked')
            .eq('id', user.id)
            .maybeSingle();
        if (profile != null && profile['is_blocked'] == true) {
          await client.auth.signOut();
          throw const AuthFailure(
            'Akun Anda sedang diblokir oleh Admin. Hubungi dukungan pelanggan.',
          );
        }
      } on AuthFailure {
        rethrow;
      } catch (_) {
        // Abaikan jika kolom is_blocked belum ditambahkan di database.
      }

      return user;
    });
  }

  /// Registers a new user in Supabase Auth and inserts initial profile data.
  Future<User> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? username,
    String? phone,
    String? address,
    String? city,
  }) {
    return _runAuthOperation((client) async {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Pendaftaran gagal. Silakan coba lagi.');
      }
      if (response.session == null) {
        throw const AuthFailure(
          'Akun dibuat, namun konfirmasi email diperlukan sebelum profil dapat disimpan.',
        );
      }

      final cleanUsername = username?.trim();
      final cleanPhone = phone?.trim();
      final cleanAddress = address?.trim();
      final cleanCity = city?.trim();

      await client.from('profiles').insert({
        'id': user.id,
        'full_name': fullName.trim(),
        if (cleanUsername != null && cleanUsername.isNotEmpty)
          'username': cleanUsername,
        if (cleanPhone != null && cleanPhone.isNotEmpty) 'phone': cleanPhone,
        if (cleanAddress != null && cleanAddress.isNotEmpty)
          'address': cleanAddress,
        if (cleanCity != null && cleanCity.isNotEmpty) 'city': cleanCity,
      });

      return user;
    });
  }

  /// Permanently deletes the current user's account via `delete_own_account` RPC
  /// and signs out the local session.
  Future<void> deleteAccount() async {
    return _runAuthOperation((client) async {
      await client.rpc('delete_own_account');
      await client.auth.signOut();
    });
  }

  Future<T> _runAuthOperation<T>(
    Future<T> Function(SupabaseClient client) action,
  ) async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    try {
      return await action(client);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_mapAuthExceptionMessage(e.message));
    } on PostgrestException catch (e) {
      throw AuthFailure(_mapPostgrestExceptionMessage(e));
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
        'Terjadi kesalahan saat memproses permintaan. Silakan coba beberapa saat lagi.',
      );
    }
  }

  String _mapAuthExceptionMessage(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Email atau password salah. Periksa kembali data Anda.';
    }
    if (lower.contains('already registered') ||
        lower.contains('already been registered') ||
        lower.contains('user_already_exists')) {
      return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
    }
    if (lower.contains('weak password') ||
        lower.contains('password should be at least')) {
      return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email Anda belum dikonfirmasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('too many requests') || lower.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat.';
    }
    if (_looksLikeNetworkError(lower)) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }
    return 'Permintaan tidak dapat diproses saat ini. Silakan coba lagi.';
  }

  String _mapPostgrestExceptionMessage(PostgrestException error) {
    if (error.code == '23505') {
      return 'Username sudah digunakan. Silakan pilih username lain.';
    }
    if (error.code == '42501') {
      return 'Izin penyimpanan profil ditolak oleh kebijakan keamanan database.';
    }
    return 'Gagal menyimpan data profil. Silakan coba lagi.';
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
