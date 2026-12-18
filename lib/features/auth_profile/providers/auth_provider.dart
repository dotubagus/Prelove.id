import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

/// State management for user authentication in auth_profile feature.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _repository.hasActiveSession;
  User? get currentUser => _repository.currentUser;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Signs out the current user and updates authentication state.
  Future<void> logout() async {
    await _repository.signOut();
    _errorMessage = null;
    notifyListeners();
  }

  /// Updates the signed-in user's password.
  Future<bool> updatePassword(String newPassword) {
    return _runAuthAction(() => _repository.updatePassword(newPassword));
  }

  /// Attempts to sign in with [email] and [password].
  /// Returns `true` when login succeeds.
  Future<bool> login({
    required String email,
    required String password,
  }) {
    return _runAuthAction(
      () => _repository.signInWithEmail(email: email, password: password),
    );
  }

  /// Registers a new account and creates the user's initial profile.
  /// Returns `true` when registration succeeds.
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? username,
    String? phone,
    String? address,
    String? city,
  }) {
    return _runAuthAction(
      () => _repository.registerWithEmail(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
        phone: phone,
        address: address,
        city: city,
      ),
    );
  }

  Future<bool> deleteAccount() {
    return _runAuthAction(() => _repository.deleteAccount());
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
