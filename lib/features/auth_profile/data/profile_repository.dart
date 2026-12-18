import 'dart:async';
import 'dart:io';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';

/// Result of attempting to detect device GPS location and reverse-geocode it.
class LocationLookupResult {
  const LocationLookupResult({
    this.city,
    this.address,
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  final String? city;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  bool get isSuccess =>
      errorMessage == null &&
      ((city?.isNotEmpty ?? false) || (address?.isNotEmpty ?? false));
}

/// Repository handling `profiles` CRUD, avatar upload, and GPS + geocoding.
class ProfileRepository {
  ProfileRepository({
    SupabaseClient? client,
    ImagePicker? imagePicker,
  })  : _injectedClient = client,
        _imagePicker = imagePicker ?? ImagePicker();

  final SupabaseClient? _injectedClient;
  final ImagePicker _imagePicker;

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
      throw const AuthFailure(
        'Sesi pengguna tidak ditemukan. Silakan masuk ulang.',
      );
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
    String? avatarUrl,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    final user = client.auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'Sesi pengguna tidak ditemukan. Silakan masuk ulang.',
      );
    }

    final cleanUsername = username?.trim();
    final cleanPhone = phone?.trim();
    final cleanCity = city?.trim();
    final cleanAddress = address?.trim();

    final payload = <String, dynamic>{
      'id': user.id,
      'full_name': fullName.trim(),
      'username':
          (cleanUsername != null && cleanUsername.isNotEmpty)
              ? cleanUsername
              : null,
      'phone':
          (cleanPhone != null && cleanPhone.isNotEmpty) ? cleanPhone : null,
      'city': (cleanCity != null && cleanCity.isNotEmpty) ? cleanCity : null,
      'address':
          (cleanAddress != null && cleanAddress.isNotEmpty)
              ? cleanAddress
              : null,
      if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
    };

    try {
      final updated =
          await client.from('profiles').upsert(payload).select().single();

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

  /// Picks an avatar image from camera or gallery, uploads to Supabase Storage
  /// `product-images` at `avatars/<user_id>/`, and updates `avatar_url`.
  Future<UserProfile?> pickAndUploadAvatar({
    required ImageSource source,
    required String fallbackFullName,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }

    final user = client.auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'Sesi pengguna tidak ditemukan. Silakan masuk ulang.',
      );
    }

    final XFile? picked = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return null;

    try {
      final bytes = await picked.readAsBytes();
      final rawExt = p.extension(picked.name).replaceFirst('.', '').toLowerCase();
      final ext = (rawExt == 'png' || rawExt == 'webp') ? rawExt : 'jpg';
      final storagePath =
          'avatars/${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await client.storage.from('product-images').uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeForExtension(ext),
            ),
          );

      final publicUrl =
          client.storage.from('product-images').getPublicUrl(storagePath);

      final cleanName = fallbackFullName.trim().isNotEmpty
          ? fallbackFullName.trim()
          : (user.email?.split('@').first ?? 'Pengguna Prelove');

      final updated = await client
          .from('profiles')
          .upsert({
            'id': user.id,
            'full_name': cleanName,
            'avatar_url': publicUrl,
          })
          .select()
          .single();

      return UserProfile.fromMap(updated, email: user.email);
    } on StorageException catch (e) {
      throw AuthFailure('Gagal mengunggah foto profil: ${e.message}');
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const AuthFailure(
          'Izin menyimpan URL foto ditolak oleh kebijakan database.',
        );
      }
      throw const AuthFailure('Gagal menyimpan URL foto profil.');
    } on SocketException {
      throw const AuthFailure(
        'Tidak ada koneksi internet. Gagal mengunggah foto profil.',
      );
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi habis waktu saat mengunggah foto profil.',
      );
    } catch (_) {
      throw const AuthFailure('Terjadi kesalahan saat mengunggah foto profil.');
    }
  }

  /// Detects device GPS position and reverse-geocodes it to city & address.
  Future<LocationLookupResult> detectCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationLookupResult(
          errorMessage:
              'Layanan GPS mati. Aktifkan GPS atau isi kota & alamat secara manual.',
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

      final placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        return LocationLookupResult(
          latitude: position.latitude,
          longitude: position.longitude,
          errorMessage:
              'Alamat tidak ditemukan dari koordinat GPS. Silakan isi kota & alamat secara manual.',
        );
      }

      final place = placemarks.first;
      final city = _extractCity(place);
      final address = _extractAddress(place);

      if (city.isEmpty && address.isEmpty) {
        return LocationLookupResult(
          latitude: position.latitude,
          longitude: position.longitude,
          errorMessage:
              'Hasil geocoding kosong. Silakan isi kota & alamat secara manual.',
        );
      }

      return LocationLookupResult(
        city: city,
        address: address,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return const LocationLookupResult(
        errorMessage:
            'Gagal mendeteksi lokasi atau geocoding gagal. Silakan isi kota & alamat secara manual.',
      );
    }
  }

  String _extractCity(Placemark place) {
    final candidates = [
      place.subAdministrativeArea,
      place.locality,
      place.administrativeArea,
    ];
    for (final item in candidates) {
      final cleaned = item?.trim() ?? '';
      if (cleaned.isNotEmpty) {
        return cleaned;
      }
    }
    return '';
  }

  String _extractAddress(Placemark place) {
    final parts = [
      place.street,
      place.subLocality,
      place.locality,
      place.subAdministrativeArea,
      place.postalCode,
    ]
        .map((e) => e?.trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    return parts.join(', ');
  }

  String _contentTypeForExtension(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
