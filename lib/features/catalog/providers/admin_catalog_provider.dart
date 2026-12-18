import 'package:flutter/foundation.dart';

import '../models/admin_dashboard_models.dart';
import '../models/product_model.dart';
import '../repositories/catalog_repository.dart';
import 'catalog_provider.dart';

/// Provider (`ChangeNotifier`) untuk Screen 15 (T15): Dasbor Admin & Kelola Produk Pasar.
class AdminCatalogProvider extends ChangeNotifier {
  AdminCatalogProvider({CatalogRepository? repository})
      : _repository = repository ?? CatalogRepository();

  final CatalogRepository _repository;

  // State verifikasi akses role admin.
  bool _isCheckingAccess = false;
  bool _hasCheckedAccess = false;
  bool _isAdmin = false;
  String? _accessErrorMessage;

  // State Tab 1 & 5: Dasbor Analitik & Keuangan Platform.
  CatalogStatus _dashboardStatus = CatalogStatus.initial;
  AdminDashboardStats _stats = const AdminDashboardStats();
  List<AdminRecentOrder> _recentOrders = const <AdminRecentOrder>[];
  List<AdminDailyTrend> _dailyTrends = const <AdminDailyTrend>[];
  List<AdminPlatformFinanceEntry> _financeEntries =
      const <AdminPlatformFinanceEntry>[];
  String? _dashboardErrorMessage;

  // State Tab 3 & 4: Kelola User & Verifikasi Seller.
  CatalogStatus _usersStatus = CatalogStatus.initial;
  List<AdminUserRecord> _users = const <AdminUserRecord>[];
  String? _usersErrorMessage;
  final Set<String> _mutatingUserIds = <String>{};

  // State Tab 2: Kelola Produk Pasar.
  CatalogStatus _productsStatus = CatalogStatus.initial;
  List<ProductModel> _products = const <ProductModel>[];
  String? _productsErrorMessage;
  String _searchQuery = '';
  String? _selectedCategoryId;
  String? _selectedStatus;
  int _productsRequestToken = 0;
  final Set<String> _mutatingProductIds = <String>{};

  bool get isCheckingAccess => _isCheckingAccess;
  bool get hasCheckedAccess => _hasCheckedAccess;
  bool get isAdmin => _isAdmin;
  String? get accessErrorMessage => _accessErrorMessage;

  CatalogStatus get dashboardStatus => _dashboardStatus;
  AdminDashboardStats get stats => _stats;
  List<AdminRecentOrder> get recentOrders =>
      List<AdminRecentOrder>.unmodifiable(_recentOrders);
  List<AdminDailyTrend> get dailyTrends =>
      List<AdminDailyTrend>.unmodifiable(_dailyTrends);
  List<AdminPlatformFinanceEntry> get financeEntries =>
      List<AdminPlatformFinanceEntry>.unmodifiable(_financeEntries);
  String? get dashboardErrorMessage => _dashboardErrorMessage;

  CatalogStatus get usersStatus => _usersStatus;
  List<AdminUserRecord> get users => List<AdminUserRecord>.unmodifiable(_users);
  List<AdminUserRecord> get pendingVerificationUsers =>
      _users.where((u) => u.isPendingVerification).toList();
  String? get usersErrorMessage => _usersErrorMessage;
  bool get isUsersLoading => _usersStatus == CatalogStatus.loading;
  bool get hasUsersError => _usersStatus == CatalogStatus.error;
  bool isUserMutating(String userId) => _mutatingUserIds.contains(userId);
  bool get isDashboardLoading => _dashboardStatus == CatalogStatus.loading;
  bool get hasDashboardError => _dashboardStatus == CatalogStatus.error;

  CatalogStatus get productsStatus => _productsStatus;
  List<ProductModel> get products => List<ProductModel>.unmodifiable(_products);
  String? get productsErrorMessage => _productsErrorMessage;
  bool get isProductsLoading => _productsStatus == CatalogStatus.loading;
  bool get hasProductsError => _productsStatus == CatalogStatus.error;
  bool get isProductsEmpty =>
      _productsStatus == CatalogStatus.loaded && _products.isEmpty;

  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get selectedStatus => _selectedStatus;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedStatus != null;

  bool isProductMutating(String productId) =>
      _mutatingProductIds.contains(productId);

  /// Memverifikasi role admin pengguna lalu memuat data analitik & produk pasar.
  Future<void> initialize() async {
    if (_isCheckingAccess) return;

    _isCheckingAccess = true;
    _accessErrorMessage = null;
    notifyListeners();

    try {
      final hasAdminRole = await _repository.isCurrentUserAdmin();
      _isAdmin = hasAdminRole;
      _hasCheckedAccess = true;
    } on CatalogRepositoryException catch (error) {
      _isAdmin = false;
      _hasCheckedAccess = true;
      _accessErrorMessage = error.message;
    } catch (_) {
      _isAdmin = false;
      _hasCheckedAccess = true;
      _accessErrorMessage = 'Gagal memverifikasi akses admin.';
    } finally {
      _isCheckingAccess = false;
    }

    notifyListeners();

    if (_isAdmin) {
      await Future.wait<void>(<Future<void>>[
        loadDashboard(),
        loadProducts(),
        loadUsers(),
      ]);
    }
  }

  /// Memuat 4 statistik utama dan 10 transaksi terbaru.
  Future<void> loadDashboard() async {
    if (!_isAdmin) return;

    _dashboardStatus = CatalogStatus.loading;
    _dashboardErrorMessage = null;
    notifyListeners();

    try {
      final data = await _repository.fetchAdminDashboardData();
      _stats = data.stats;
      _recentOrders = data.recentOrders;
      _dailyTrends = data.dailyTrends;
      _financeEntries = data.financeEntries;
      _dashboardStatus = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      _dashboardErrorMessage = error.message;
      _dashboardStatus = CatalogStatus.error;
    } catch (_) {
      _dashboardErrorMessage = 'Terjadi kesalahan saat memuat dasbor analitik.';
      _dashboardStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Memuat semua produk pasar sesuai filter pencarian, kategori, dan status.
  Future<void> loadProducts() async {
    if (!_isAdmin) return;

    final requestToken = ++_productsRequestToken;
    _productsStatus = CatalogStatus.loading;
    _productsErrorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchAllProductsForAdmin(
        query: _searchQuery,
        categoryId: _selectedCategoryId,
        status: _selectedStatus,
      );

      if (requestToken != _productsRequestToken) return;
      _products = result;
      _productsStatus = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      if (requestToken != _productsRequestToken) return;
      _productsErrorMessage = error.message;
      _productsStatus = CatalogStatus.error;
    } catch (_) {
      if (requestToken != _productsRequestToken) return;
      _productsErrorMessage = 'Terjadi kesalahan saat memuat produk pasar.';
      _productsStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Menerapkan filter pada Tab Kelola Produk Pasar.
  Future<void> applyProductFilters({
    String? query,
    String? categoryId,
    bool updateCategory = false,
    String? status,
    bool updateStatus = false,
  }) async {
    if (query != null) {
      _searchQuery = query.trim();
    }
    if (updateCategory) {
      _selectedCategoryId = findCatalogCategoryById(categoryId)?.id;
    }
    if (updateStatus) {
      final normalized = status?.trim().toLowerCase();
      _selectedStatus =
          (normalized != null && catalogProductStatuses.contains(normalized))
              ? normalized
              : null;
    }

    await loadProducts();
  }

  /// Menghapus semua filter pada Tab Kelola Produk Pasar.
  Future<void> resetProductFilters() async {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedStatus = null;
    await loadProducts();
  }

  /// Mengubah status produk antara `active` dan `inactive` (jika `sold`, diaktifkan).
  Future<ProductModel> toggleProductActiveStatus(ProductModel product) async {
    final targetStatus = product.status == 'active' ? 'inactive' : 'active';
    _mutatingProductIds.add(product.id);
    notifyListeners();

    try {
      final updated = await _repository.updateProductStatus(
        productId: product.id,
        status: targetStatus,
      );

      final wasActive = product.status == 'active';
      final isNowActive = updated.status == 'active';
      if (wasActive != isNowActive) {
        final nextCount = (_stats.totalActiveProducts + (isNowActive ? 1 : -1))
            .clamp(0, 1 << 30);
        _stats = _stats.copyWith(totalActiveProducts: nextCount);
      }

      if (_selectedStatus != null && updated.status != _selectedStatus) {
        _products = _products.where((item) => item.id != updated.id).toList();
      } else {
        _products = _products
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
      }

      return updated;
    } finally {
      _mutatingProductIds.remove(product.id);
      notifyListeners();
    }
  }

  /// Menghapus produk dari pasar dan menyinkronkan statistik lokal.
  Future<void> deleteProduct(ProductModel product) async {
    _mutatingProductIds.add(product.id);
    notifyListeners();

    try {
      await _repository.deleteProduct(product.id);
      _products = _products.where((item) => item.id != product.id).toList();

      if (product.status == 'active') {
        final nextCount = (_stats.totalActiveProducts - 1).clamp(0, 1 << 30);
        _stats = _stats.copyWith(totalActiveProducts: nextCount);
      }
    } finally {
      _mutatingProductIds.remove(product.id);
      notifyListeners();
    }
  }

  /// Memuat semua user/seller untuk Tab Kelola User & Verifikasi Seller.
  Future<void> loadUsers() async {
    if (!_isAdmin) return;

    _usersStatus = CatalogStatus.loading;
    _usersErrorMessage = null;
    notifyListeners();

    try {
      _users = await _repository.fetchAllUsersForAdmin();
      _usersStatus = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      _usersErrorMessage = error.message;
      _usersStatus = CatalogStatus.error;
    } catch (_) {
      _usersErrorMessage = 'Terjadi kesalahan saat memuat daftar user.';
      _usersStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Memblokir atau membuka blokir akun user/seller.
  Future<AdminUserRecord> toggleUserBlocked(AdminUserRecord user) async {
    _mutatingUserIds.add(user.id);
    notifyListeners();

    try {
      final updated = await _repository.setUserBlocked(
        userId: user.id,
        isBlocked: !user.isBlocked,
      );
      _users = _users
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return updated;
    } finally {
      _mutatingUserIds.remove(user.id);
      notifyListeners();
    }
  }

  /// Menyetujui atau menolak pengajuan verifikasi user menjadi `seller`.
  Future<AdminUserRecord> verifySeller({
    required AdminUserRecord user,
    required bool approve,
  }) async {
    _mutatingUserIds.add(user.id);
    notifyListeners();

    try {
      final updated = await _repository.verifySellerRequest(
        userId: user.id,
        approve: approve,
      );
      _users = _users
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return updated;
    } finally {
      _mutatingUserIds.remove(user.id);
      notifyListeners();
    }
  }
}
