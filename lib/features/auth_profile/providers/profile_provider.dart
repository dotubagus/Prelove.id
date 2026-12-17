import 'package:flutter/foundation.dart';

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
  String? _errorMessage;
  String? _locationMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLocating => _isLocating;
  String? get errorMessage => _errorMessage;
  String? get locationMessage => _locationMessage;

  void clearMessages() {
    if (_errorMessage == null && _locationMessage == null) return;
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

  /// Detects device GPS location and returns formatted coordinate note if found.
  Future<String?> detectGpsAddressNote() async {
    _isLocating = true;
    _locationMessage = null;
    notifyListeners();

    final result = await _repository.detectCurrentLocation();
    _isLocating = false;

    if (!result.isSuccess) {
      _locationMessage = result.errorMessage;
      notifyListeners();
      return null;
    }

    final lat = result.latitude!.toStringAsFixed(5);
    final lng = result.longitude!.toStringAsFixed(5);
    _locationMessage = 'Koordinat GPS terdeteksi ($lat, $lng).';
    notifyListeners();
    return 'Titik GPS: $lat, $lng';
  }
}
