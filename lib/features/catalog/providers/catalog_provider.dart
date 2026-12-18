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
  Map<String, int> _acceptedOfferPrices = const <String, int>{};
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

  // State khusus Detail Produk & Wishlist Offline SQLite (T06).
  CatalogStatus _detailStatus = CatalogStatus.initial;
  ProductModel? _selectedProduct;
  String? _detailErrorMessage;
  CatalogStatus _wishlistStatus = CatalogStatus.initial;
  List<WishlistItemModel> _wishlistItems = const <WishlistItemModel>[];
  Set<String> _wishlistIds = <String>{};
  String? _wishlistErrorMessage;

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

  CatalogStatus get detailStatus => _detailStatus;
  ProductModel? get selectedProduct => _selectedProduct;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get isDetailLoading => _detailStatus == CatalogStatus.loading;
  bool get hasDetailError => _detailStatus == CatalogStatus.error;
  bool get isDetailEmpty =>
      _detailStatus == CatalogStatus.loaded && _selectedProduct == null;

  CatalogStatus get wishlistStatus => _wishlistStatus;
  List<WishlistItemModel> get wishlistItems =>
      List<WishlistItemModel>.unmodifiable(_wishlistItems);
  String? get wishlistErrorMessage => _wishlistErrorMessage;
  int get wishlistCount => _wishlistItems.length;
  bool get isWishlistLoading => _wishlistStatus == CatalogStatus.loading;
  bool get hasWishlistError => _wishlistStatus == CatalogStatus.error;
  bool get isWishlistEmpty =>
      _wishlistStatus == CatalogStatus.loaded && _wishlistItems.isEmpty;

  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  int? acceptedOfferPriceFor(String productId) =>
      _acceptedOfferPrices[productId];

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
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _repository.fetchActiveProducts(),
        _repository.fetchAcceptedOfferPricesForCurrentUser(),
      ]);
      _allProducts = results[0] as List<ProductModel>;
      _acceptedOfferPrices = results[1] as Map<String, int>;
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

  /// Memperbarui peta harga nego yang disetujui untuk user yang sedang login.
  Future<void> refreshAcceptedOffers() async {
    _acceptedOfferPrices =
        await _repository.fetchAcceptedOfferPricesForCurrentUser();
    notifyListeners();
  }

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
      final searchFuture = _repository.searchProducts(
        query: _searchQuery,
        categoryId: _filterCategoryId,
        condition: _filterCondition,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sortBy: _sortBy,
      );
      final offersFuture = _repository.fetchAcceptedOfferPricesForCurrentUser();
      final results = await searchFuture;
      final offers = await offersFuture;

      if (requestToken != _searchRequestToken) return;
      _searchResults = results;
      _acceptedOfferPrices = offers;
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

  /// Memuat detail produk. Jika [initialProduct] diberikan, data langsung
  /// ditampilkan agar tetap dapat dilihat meskipun sedang offline.
  Future<void> loadProductDetail({
    required String productId,
    ProductModel? initialProduct,
  }) async {
    if (initialProduct != null) {
      _selectedProduct = initialProduct;
      _detailErrorMessage = null;
      _detailStatus = CatalogStatus.loaded;
      notifyListeners();
      await _syncSingleWishlistStatus(productId);
      return;
    }

    _detailStatus = CatalogStatus.loading;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      final product = await _repository.fetchProductById(productId);
      _selectedProduct = product;
      _detailStatus = CatalogStatus.loaded;
      if (product != null) {
        await _syncSingleWishlistStatus(product.id);
      }
    } on CatalogRepositoryException catch (error) {
      _detailErrorMessage = error.message;
      _detailStatus = CatalogStatus.error;
    } catch (_) {
      _detailErrorMessage =
          'Terjadi kesalahan yang tidak terduga saat memuat detail produk.';
      _detailStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Memuat ulang detail produk terbaru dari Supabase (mis. pull-to-refresh).
  Future<void> refreshProductDetail(String productId) async {
    _detailStatus = CatalogStatus.loading;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      final product = await _repository.fetchProductById(productId);
      _selectedProduct = product;
      _detailStatus = CatalogStatus.loaded;
      if (product != null) {
        await _syncSingleWishlistStatus(product.id);
      }
    } on CatalogRepositoryException catch (error) {
      _detailErrorMessage = error.message;
      _detailStatus = CatalogStatus.error;
    } catch (_) {
      _detailErrorMessage =
          'Terjadi kesalahan yang tidak terduga saat memuat ulang detail produk.';
      _detailStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  Future<void> _syncSingleWishlistStatus(String productId) async {
    try {
      final saved = await _repository.isInWishlist(productId);
      final updated = Set<String>.from(_wishlistIds);
      if (saved) {
        updated.add(productId);
      } else {
        updated.remove(productId);
      }
      _wishlistIds = updated;
      notifyListeners();
    } catch (_) {
      // Abaikan kegagalan sinkronisasi tunggal agar tidak menutupi tampilan detail.
    }
  }

  /// Memuat daftar barang disukai dari SQLite lokal (`wishlist_items`).
  Future<void> loadWishlist({bool forceRefresh = false}) async {
    if (_wishlistStatus == CatalogStatus.loading) return;
    if (!forceRefresh && _wishlistStatus == CatalogStatus.loaded) return;

    _wishlistStatus = CatalogStatus.loading;
    _wishlistErrorMessage = null;
    notifyListeners();

    try {
      final items = await _repository.fetchWishlistItems();
      _wishlistItems = items;
      _wishlistIds = items.map((item) => item.productId).toSet();
      _wishlistStatus = CatalogStatus.loaded;
    } on CatalogRepositoryException catch (error) {
      _wishlistErrorMessage = error.message;
      _wishlistStatus = CatalogStatus.error;
    } catch (_) {
      _wishlistErrorMessage =
          'Terjadi kesalahan saat membaca daftar barang disukai.';
      _wishlistStatus = CatalogStatus.error;
    }

    notifyListeners();
  }

  /// Menyimpan atau menghapus [product] dari wishlist SQLite lokal.
  /// Mengembalikan `true` jika ditambahkan, `false` jika dihapus,
  /// atau melempar [CatalogRepositoryException] bila operasi lokal gagal.
  Future<bool> toggleWishlist(ProductModel product) async {
    final currentlySaved = _wishlistIds.contains(product.id);
    if (currentlySaved) {
      await _repository.removeFromWishlist(product.id);
      _wishlistIds = Set<String>.from(_wishlistIds)..remove(product.id);
      _wishlistItems = _wishlistItems
          .where((item) => item.productId != product.id)
          .toList();
      if (_wishlistStatus == CatalogStatus.initial) {
        _wishlistStatus = CatalogStatus.loaded;
      }
      notifyListeners();
      return false;
    } else {
      await _repository.addToWishlist(product);
      final newItem = WishlistItemModel.fromProduct(product);
      _wishlistIds = Set<String>.from(_wishlistIds)..add(product.id);
      _wishlistItems = <WishlistItemModel>[
        newItem,
        ..._wishlistItems.where((item) => item.productId != product.id),
      ];
      if (_wishlistStatus == CatalogStatus.initial) {
        _wishlistStatus = CatalogStatus.loaded;
      }
      notifyListeners();
      return true;
    }
  }

  /// Menghapus satu item dari wishlist SQLite lokal berdasarkan [productId].
  Future<void> removeWishlistItem(String productId) async {
    await _repository.removeFromWishlist(productId);
    _wishlistIds = Set<String>.from(_wishlistIds)..remove(productId);
    _wishlistItems = _wishlistItems
        .where((item) => item.productId != productId)
        .toList();
    notifyListeners();
  }
}
