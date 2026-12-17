import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';

/// Result of attempting to detect device GPS location.
class LocationLookupResult {
  const LocationLookupResult({
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  bool get isSuccess => latitude != null && longitude != null;
}

/// Repository handling `profiles` CRUD and GPS location detection.
class ProfileRepository {
  ProfileRepository({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!EnvConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

  /// Fetches the current user's profile from `public.profiles`.
  Future<UserProfile> fetchCurrentProfile() async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    final user = client.auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sesi pengguna tidak ditemukan. Silakan masuk ulang.');
    }

    try {
      final data = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        return UserProfile(
          id: user.id,
          fullName: user.email?.split('@').first ?? 'Pengguna Prelove',
          email: user.email,
        );
      }

      return UserProfile.fromMap(data, email: user.email);
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const AuthFailure(
          'Izin membaca profil ditolak oleh kebijakan database.',
        );
      }
      throw const AuthFailure('Gagal memuat data profil. Silakan coba lagi.');
    } on SocketException {
      throw const AuthFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    } catch (_) {
      throw const AuthFailure('Terjadi kesalahan saat memuat profil.');
    }
  }

  /// Saves updates to the current user's profile in `public.profiles`.
  Future<UserProfile> saveProfile({
    required String fullName,
    String? username,
    String? phone,
    String? city,
    String? address,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    final user = client.auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sesi pengguna tidak ditemukan. Silakan masuk ulang.');
    }

    final cleanUsername = username?.trim();
    final cleanPhone = phone?.trim();
    final cleanCity = city?.trim();
    final cleanAddress = address?.trim();

    final payload = <String, dynamic>{
      'id': user.id,
      'full_name': fullName.trim(),
      'username':
          (cleanUsername != null && cleanUsername.isNotEmpty) ? cleanUsername : null,
      'phone': (cleanPhone != null && cleanPhone.isNotEmpty) ? cleanPhone : null,
      'city': (cleanCity != null && cleanCity.isNotEmpty) ? cleanCity : null,
      'address':
          (cleanAddress != null && cleanAddress.isNotEmpty) ? cleanAddress : null,
    };

    try {
      final updated = await client
          .from('profiles')
          .upsert(payload)
          .select()
          .single();

      return UserProfile.fromMap(updated, email: user.email);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure(
          'Username sudah digunakan. Silakan pilih username lain.',
        );
      }
      if (e.code == '42501') {
        throw const AuthFailure(
          'Izin penyimpanan profil ditolak oleh kebijakan keamanan database.',
        );
      }
      throw const AuthFailure('Gagal menyimpan profil. Silakan coba lagi.');
    } on SocketException {
      throw const AuthFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    } catch (_) {
      throw const AuthFailure('Terjadi kesalahan saat menyimpan profil.');
    }
  }

  /// Attempts to read current GPS coordinates without crashing if denied.
  Future<LocationLookupResult> detectCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationLookupResult(
          errorMessage:
              'Layanan GPS nonaktif. Silakan aktifkan GPS atau isi alamat secara manual.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationLookupResult(
          errorMessage:
              'Izin lokasi ditolak. Silakan isi kota dan alamat pengiriman secara manual.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return LocationLookupResult(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return const LocationLookupResult(
        errorMessage:
            'Tidak dapat mendeteksi lokasi GPS. Silakan isi alamat secara manual.',
      );
    }
  }
}
