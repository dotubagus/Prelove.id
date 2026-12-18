import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/wallet_repository.dart';
import '../models/wallet_models.dart';

/// State management for Screen 13 (Dompet & Mutasi Saldo).
///
/// Follows unidirectional architecture:
/// `WalletScreen -> WalletProvider -> WalletRepository`.
class WalletProvider extends ChangeNotifier {
  WalletProvider({WalletRepository? repository})
      : _repository = repository ?? WalletRepository();

  final WalletRepository _repository;

  WalletSummary _summary = WalletSummary.empty;
  WalletScope _selectedScope = WalletScope.user;
  WalletMutationFilter _selectedFilter = WalletMutationFilter.all;

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  bool _hideBalance = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  bool _disposed = false;

  WalletSummary get summary => _summary;
  WalletScope get selectedScope => _selectedScope;
  int get userBalance => _summary.userBalance;
  int get sellerBalance => _summary.sellerBalance;
  int get activeBalance => _summary.balanceForScope(_selectedScope);
  int get pendingBalance =>
      _selectedScope == WalletScope.seller ? _summary.pendingBalance : 0;
  int get totalCredit => _summary.totalCredit;
  int get totalDebit => _summary.totalDebit;

  UnmodifiableListView<WalletMutation> get mutations =>
      UnmodifiableListView(_summary.mutations);

  WalletMutationFilter get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hideBalance => _hideBalance;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  List<WalletMutation> get scopedMutations =>
      _summary.mutationsForScope(_selectedScope);

  List<WalletMutation> get filteredMutations =>
      scopedMutations.where((m) => _selectedFilter.matches(m)).toList();

  int countForFilter(WalletMutationFilter filter) {
    final scoped = scopedMutations;
    if (filter == WalletMutationFilter.all) return scoped.length;
    return scoped.where((m) => filter.matches(m)).length;
  }

  bool get hasFatalError =>
      !_isLoading && _errorMessage != null && !_hasLoaded;

  bool get isEmpty =>
      !_isLoading && !hasFatalError && filteredMutations.isEmpty;

  /// Loads active balance, pending escrow, and mutation history.
  Future<void> loadWallet({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      _actionErrorMessage = null;
      _safeNotify();
    }

    try {
      final fetched = await _repository.fetchWalletSummary();
      _summary = fetched;
      _hasLoaded = true;
      _errorMessage = null;
    } on WalletFailure catch (e) {
      if (!_hasLoaded) {
        _errorMessage = e.message;
      } else {
        _actionErrorMessage = e.message;
      }
    } catch (_) {
      const fallback =
          'Terjadi kesalahan saat memuat saldo dompet. Silakan coba lagi.';
      if (!_hasLoaded) {
        _errorMessage = fallback;
      } else {
        _actionErrorMessage = fallback;
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Switches active view between `Dompet User` and `Dompet Seller`.
  void setScope(WalletScope scope) {
    if (_selectedScope == scope) return;
    _selectedScope = scope;
    _safeNotify();
  }

  /// Updates the active mutation filter (`Semua`, `Masuk`, `Keluar`).
  void setFilter(WalletMutationFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    _safeNotify();
  }

  /// Toggles visibility of the balance figure for privacy.
  void toggleHideBalance() {
    _hideBalance = !_hideBalance;
    _safeNotify();
  }

  /// Records a Top-Up Saldo mutation and updates active balance immediately.
  Future<WalletMutation?> submitTopUp({
    required int amount,
    required String paymentMethod,
    String? note,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.recordTopUp(
        amount: amount,
        paymentMethod: paymentMethod,
        note: note,
      );
      _summary = WalletSummary.fromMutations([created, ..._summary.mutations]);
      _hasLoaded = true;
      _isSubmitting = false;
      _safeNotify();
      return created;
    } on WalletFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSubmitting = false;
      _safeNotify();
      return null;
    } catch (_) {
      _actionErrorMessage = 'Gagal melakukan top-up saldo. Silakan coba lagi.';
      _isSubmitting = false;
      _safeNotify();
      return null;
    }
  }

  /// Deducts Dompet User balance when paying checkout via Wallet.
  Future<WalletMutation?> payWithUserWallet({
    required int amount,
    required String referenceCode,
    required String productSummary,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.recordWalletPurchase(
        amount: amount,
        currentUserBalance: _summary.userBalance,
        referenceCode: referenceCode,
        productSummary: productSummary,
      );
      _summary = WalletSummary.fromMutations([created, ..._summary.mutations]);
      _hasLoaded = true;
      _isSubmitting = false;
      _safeNotify();
      return created;
    } on WalletFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSubmitting = false;
      _safeNotify();
      return null;
    } catch (_) {
      _actionErrorMessage = 'Gagal memproses pembayaran Dompet User.';
      _isSubmitting = false;
      _safeNotify();
      return null;
    }
  }

  /// Records a Tarik Saldo mutation and deducts from active scope balance immediately.
  Future<WalletMutation?> submitWithdrawal({
    required int amount,
    required String bankName,
    required String accountNumber,
    required String accountHolder,
    WalletScope? scope,
  }) async {
    if (_isSubmitting) return null;
    final targetScope = scope ?? _selectedScope;

    _isSubmitting = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.recordWithdrawal(
        amount: amount,
        currentActiveBalance: _summary.balanceForScope(targetScope),
        bankName: bankName,
        accountNumber: accountNumber,
        accountHolder: accountHolder,
        scope: targetScope,
      );
      _summary = WalletSummary.fromMutations([created, ..._summary.mutations]);
      _hasLoaded = true;
      _isSubmitting = false;
      _safeNotify();
      return created;
    } on WalletFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSubmitting = false;
      _safeNotify();
      return null;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengajukan penarikan saldo. Silakan coba lagi.';
      _isSubmitting = false;
      _safeNotify();
      return null;
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
