import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../repositories/catalog_repository.dart';

/// Status state untuk memuat data katalog produk.
enum CatalogStatus { initial, loading, loaded, error }

/// Provider (`ChangeNotifier`) untuk mengelola state Beranda & Katalog Terbaru.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider({CatalogRepository? repository})
      : _repository = repository ?? CatalogRepository();

  final CatalogRepository _repository;

  CatalogStatus _status = CatalogStatus.initial;
  List<ProductModel> _allProducts = const <ProductModel>[];
  String? _selectedCategoryId;
  String? _errorMessage;

  // State khusus layar Pencarian & Filter (T05).
  CatalogStatus _searchStatus = CatalogStatus.initial;
  List<ProductModel> _searchResults = const <ProductModel>[];
  String? _searchErrorMessage;
  String _searchQuery = '';
  String? _filterCategoryId;
  String? _filterCondition;
  int? _minPrice;
  int? _maxPrice;
  CatalogSortOption _sortBy = CatalogSortOption.newest;
  int _searchRequestToken = 0;

  CatalogStatus get status => _status;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == CatalogStatus.loading;
  bool get hasError => _status == CatalogStatus.error;

  CatalogStatus get searchStatus => _searchStatus;
  List<ProductModel> get searchResults =>
      List<ProductModel>.unmodifiable(_searchResults);
  String? get searchErrorMessage => _searchErrorMessage;
  bool get isSearching => _searchStatus == CatalogStatus.loading;
  bool get hasSearchError => _searchStatus == CatalogStatus.error;
  bool get isSearchEmpty =>
      _searchStatus == CatalogStatus.loaded && _searchResults.isEmpty;

  String get searchQuery => _searchQuery;
  String? get filterCategoryId => _filterCategoryId;
  String? get filterCondition => _filterCondition;
  int? get minPrice => _minPrice;
  int? get maxPrice => _maxPrice;
  CatalogSortOption get sortBy => _sortBy;

  bool get hasActiveFilters => activeFilterCount > 0;

  int get activeFilterCount {
    var count = 0;
    if (_searchQuery.trim().isNotEmpty) count++;
    if (_filterCategoryId != null) count++;
    if (_filterCondition != null) count++;
    if (_minPrice != null) count++;
    if (_maxPrice != null) count++;
    if (_sortBy != CatalogSortOption.newest) count++;
    return count;
  }

  /// Kategori yang sedang aktif dipilih pada beranda, atau `null` jika semua.
  CatalogCategory? get selectedCategory =>
      findCatalogCategoryById(_selectedCategoryId);

  /// Seluruh produk aktif yang berhasil dimuat dari server.
  List<ProductModel> get allProducts => List<ProductModel>.unmodifiable(_allProducts);

  /// Daftar produk yang ditampilkan setelah disaring berdasarkan kategori terpilih.
  List<ProductModel> get products {
    final activeCategory = selectedCategory;
    if (activeCategory == null) {
      return allProducts;
    }
    return List<ProductModel>.unmodifiable(
      _allProducts.where((product) => activeCategory.matches(product.category)),
    );
  }

  bool get isEmpty => _status == CatalogStatus.loaded && products.isEmpty;

  /// Memuat produk aktif dari [CatalogRepository].
  Future<void> loadProducts({bool forceRefresh = false}) async {
    if (_status == CatalogStatus.loading) return;
    if (!forceRefresh && _status == CatalogStatus.loaded) return;

    _status = CatalogStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _allProducts = await _repository.fetchActiveProducts();
      _status = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      _errorMessage = error.message;
      _status = CatalogStatus.error;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan yang tidak terduga saat memuat katalog.';
      _status = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Memuat ulang data katalog dari server (mis. saat pull-to-refresh atau retry).
  Future<void> refreshProducts() => loadProducts(forceRefresh: true);

  /// Memilih atau membatalkan pilihan kategori.
  void selectCategory(String? categoryId) {
    final nextCategoryId = _selectedCategoryId == categoryId ? null : categoryId;
    if (_selectedCategoryId == nextCategoryId) return;
    _selectedCategoryId = nextCategoryId;
    notifyListeners();
  }

  /// Menghapus filter kategori agar semua produk aktif tampil kembali.
  void clearCategory() {
    if (_selectedCategoryId == null) return;
    _selectedCategoryId = null;
    notifyListeners();
  }

  /// Menyiapkan filter awal saat membuka layar Pencarian & Filter (T05).
  void prepareSearch({
    String? initialQuery,
    String? initialCategoryId,
  }) {
    _searchQuery = initialQuery?.trim() ?? '';
    _filterCategoryId =
        findCatalogCategoryById(initialCategoryId)?.id;
    _filterCondition = null;
    _minPrice = null;
    _maxPrice = null;
    _sortBy = CatalogSortOption.newest;
    _searchErrorMessage = null;
    notifyListeners();
  }

  /// Menerapkan perubahan filter lalu menjalankan pencarian ke repository.
  Future<void> applySearchFilters({
    String? query,
    String? categoryId,
    bool updateCategory = false,
    String? condition,
    bool updateCondition = false,
    int? minPrice,
    bool updateMinPrice = false,
    int? maxPrice,
    bool updateMaxPrice = false,
    CatalogSortOption? sortBy,
  }) async {
    if (query != null) {
      _searchQuery = query.trim();
    }
    if (updateCategory) {
      _filterCategoryId =
          findCatalogCategoryById(categoryId)?.id;
    }
    if (updateCondition) {
      _filterCondition = (condition != null && condition.trim().isNotEmpty)
          ? condition.trim()
          : null;
    }
    if (updateMinPrice) {
      _minPrice = minPrice;
    }
    if (updateMaxPrice) {
      _maxPrice = maxPrice;
    }
    if (sortBy != null) {
      _sortBy = sortBy;
    }

    await executeSearch();
  }

  /// Menjalankan query pencarian & filter ke [CatalogRepository].
  Future<void> executeSearch() async {
    final requestToken = ++_searchRequestToken;
    _searchStatus = CatalogStatus.loading;
    _searchErrorMessage = null;
    notifyListeners();

    try {
      final results = await _repository.searchProducts(
        query: _searchQuery,
        categoryId: _filterCategoryId,
        condition: _filterCondition,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sortBy: _sortBy,
      );

      if (requestToken != _searchRequestToken) return;
      _searchResults = results;
      _searchStatus = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      if (requestToken != _searchRequestToken) return;
      _searchErrorMessage = error.message;
      _searchStatus = CatalogStatus.error;
    } catch (_) {
      if (requestToken != _searchRequestToken) return;
      _searchErrorMessage =
          'Terjadi kesalahan yang tidak terduga saat mencari produk.';
      _searchStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Mengatur ulang semua filter pencarian ke default lalu memuat ulang hasil.
  Future<void> resetAllFilters() async {
    _searchQuery = '';
    _filterCategoryId = null;
    _filterCondition = null;
    _minPrice = null;
    _maxPrice = null;
    _sortBy = CatalogSortOption.newest;
    _searchErrorMessage = null;
    await executeSearch();
  }
}
