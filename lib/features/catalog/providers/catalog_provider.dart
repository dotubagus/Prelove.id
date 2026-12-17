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

  CatalogStatus get status => _status;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == CatalogStatus.loading;
  bool get hasError => _status == CatalogStatus.error;

  /// Kategori yang sedang aktif dipilih, atau `null` jika menampilkan semua.
  CatalogCategory? get selectedCategory {
    if (_selectedCategoryId == null) return null;
    for (final category in catalogCategories) {
      if (category.id == _selectedCategoryId) {
        return category;
      }
    }
    return null;
  }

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
}
