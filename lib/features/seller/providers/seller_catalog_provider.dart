import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/seller_product.dart';
import '../repositories/seller_product_repository.dart';

/// State management (ChangeNotifier) untuk Dashboard Katalog Toko (T10).
class SellerCatalogProvider extends ChangeNotifier {
  SellerCatalogProvider({
    required this._repository,
  });

  final SellerProductRepository _repository;

  List<SellerProduct> _products = const [];
  SellerProductStatus? _statusFilter;
  bool _isLoading = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  final Set<String> _processingProductIds = <String>{};
  bool _isDisposed = false;

  List<SellerProduct> get allProducts => UnmodifiableListView(_products);

  List<SellerProduct> get filteredProducts {
    if (_statusFilter == null) return UnmodifiableListView(_products);
    return UnmodifiableListView(
      _products.where((product) => product.status == _statusFilter),
    );
  }

  SellerProductStatus? get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  int get totalCount => _products.length;
  int get activeCount =>
      _products.where((p) => p.status == SellerProductStatus.active).length;
  int get inactiveCount =>
      _products.where((p) => p.status == SellerProductStatus.inactive).length;
  int get soldCount =>
      _products.where((p) => p.status == SellerProductStatus.sold).length;

  bool isProductProcessing(String productId) =>
      _processingProductIds.contains(productId);

  void setStatusFilter(SellerProductStatus? status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _safeNotify();
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    _safeNotify();
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final items = await _repository.fetchMyProducts();
      _products = items;
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar produk.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> toggleProductStatus(SellerProduct product) async {
    if (!product.status.isToggleable) {
      _actionErrorMessage =
          'Produk berstatus Terjual tidak dapat diubah ke Aktif/Nonaktif.';
      _safeNotify();
      return false;
    }
    if (_processingProductIds.contains(product.id)) return false;

    _processingProductIds.add(product.id);
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.updateProductStatus(
        productId: product.id,
        status: product.status.toggled,
      );
      _products = _products
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal memperbarui status produk.';
      return false;
    } finally {
      _processingProductIds.remove(product.id);
      _safeNotify();
    }
  }

  Future<bool> deleteProduct(String productId) async {
    if (_processingProductIds.contains(productId)) return false;

    _processingProductIds.add(productId);
    _actionErrorMessage = null;
    _safeNotify();

    try {
      await _repository.deleteProduct(productId);
      _products = _products.where((item) => item.id != productId).toList();
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menghapus produk.';
      return false;
    } finally {
      _processingProductIds.remove(productId);
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
