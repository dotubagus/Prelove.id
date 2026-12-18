import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../models/user_profile.dart';

/// State management for Screen 3 (Profil, Alamat GPS/Manual, & About Tim).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ProfileRepository? repository})
      : _repository = repository ?? ProfileRepository();

  final ProfileRepository _repository;

  UserProfile? _profile;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLocating = false;
  bool _isUploadingAvatar = false;
  String? _errorMessage;
  String? _locationMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLocating => _isLocating;
  bool get isUploadingAvatar => _isUploadingAvatar;
  String? get errorMessage => _errorMessage;
  String? get locationMessage => _locationMessage;

  void clearMessages() {
    if (_errorMessage == null && _locationMessage == null) return;
    _errorMessage = null;
    _locationMessage = null;
    notifyListeners();
  }

  /// Clears cached profile state (e.g. on logout or account switch).
  void reset() {
    _profile = null;
    _isLoading = false;
    _isSaving = false;
    _isLocating = false;
    _isUploadingAvatar = false;
    _errorMessage = null;
    _locationMessage = null;
    notifyListeners();
  }

  /// Loads the authenticated user's profile.
  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.fetchCurrentProfile();
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat data profil.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Saves updated profile and shipping address fields.
  Future<bool> saveProfile({
    required String fullName,
    String? username,
    String? phone,
    String? city,
    String? address,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.saveProfile(
        fullName: fullName,
        username: username,
        phone: phone,
        city: city,
        address: address,
        avatarUrl: _profile?.avatarUrl,
      );
      _isSaving = false;
      notifyListeners();
      return true;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      _isSaving = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menyimpan profil.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  /// Picks an avatar image from [source], uploads it, and updates `avatar_url`.
  Future<bool> uploadAvatar({
    required ImageSource source,
    required String fallbackFullName,
  }) async {
    _isUploadingAvatar = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.pickAndUploadAvatar(
        source: source,
        fallbackFullName: fallbackFullName,
      );
      if (updated != null) {
        _profile = updated;
      }
      _isUploadingAvatar = false;
      notifyListeners();
      return updated != null;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengunggah foto profil.';
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    }
  }

  /// Detects device GPS location and reverse-geocodes it into city & address.
  Future<LocationLookupResult> detectLocation() async {
    _isLocating = true;
    _locationMessage = null;
    notifyListeners();

    final result = await _repository.detectCurrentLocation();
    _isLocating = false;

    if (result.isSuccess) {
      _locationMessage =
          'Lokasi berhasil dideteksi. Periksa kembali kota dan alamat sebelum menyimpan.';
    } else {
      _locationMessage = result.errorMessage;
    }

    notifyListeners();
    return result;
  }
}
