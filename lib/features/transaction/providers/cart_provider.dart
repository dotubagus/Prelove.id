import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/cart_repository.dart';
import '../models/cart_models.dart';

/// State management for Screen 8 (Keranjang Belanja).
///
/// Follows unidirectional architecture:
/// `CartScreen -> CartProvider -> CartRepository`.
class CartProvider extends ChangeNotifier {
  CartProvider({
    CartRepository? repository,
    this.serviceFeeRate = CartPriceSummary.defaultServiceFeeRate,
    this.taxRate = CartPriceSummary.defaultTaxRate,
  }) : _repository = repository ?? CartRepository();

  final CartRepository _repository;
  final double serviceFeeRate;
  final double taxRate;

  final List<CartItem> _items = [];
  final Set<String> _selectedIds = {};
  final Set<String> _updatingItemIds = {};

  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  bool _isRemovingSelected = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  bool _disposed = false;

  UnmodifiableListView<CartItem> get items => UnmodifiableListView(_items);
  UnmodifiableSetView<String> get selectedIds =>
      UnmodifiableSetView(_selectedIds);

  bool get isLoading => _isLoading;
  bool get isRemovingSelected => _isRemovingSelected;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  bool get isEmpty => !_isLoading && _errorMessage == null && _items.isEmpty;
  bool get hasFatalError =>
      !_isLoading && _errorMessage != null && _items.isEmpty;

  bool isItemBusy(String cartItemId) =>
      _updatingItemIds.contains(cartItemId) || _isRemovingSelected;

  bool isSelected(String cartItemId) => _selectedIds.contains(cartItemId);

  /// All cart items whose product is currently active and in stock.
  List<CartItem> get selectableItems =>
      _items.where((item) => item.isAvailable).toList();

  /// Currently checked and available items included in price summary.
  List<CartItem> get selectedItems => _items
      .where((item) => item.isAvailable && _selectedIds.contains(item.id))
      .toList();

  /// True when every available item in the cart is checked.
  bool get isAllSelected {
    final available = selectableItems;
    if (available.isEmpty) return false;
    return available.every((item) => _selectedIds.contains(item.id));
  }

  /// Automatic price summary (subtotal, biaya layanan, PPN 11%, total harga)
  /// computed from [selectedItems].
  CartPriceSummary get priceSummary => CartPriceSummary.fromItems(
        selectedItems,
        serviceFeeRate: serviceFeeRate,
        taxRate: taxRate,
      );

  /// Loads cart items from Supabase `public.cart_items`.
  Future<void> loadCart({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      _actionErrorMessage = null;
      _safeNotify();
    }

    try {
      final fetched = await _repository.fetchCartItems();

      _items
        ..clear()
        ..addAll(fetched);

      final availableIds =
          fetched.where((item) => item.isAvailable).map((item) => item.id).toSet();

      if (!_hasLoadedOnce) {
        _selectedIds
          ..clear()
          ..addAll(availableIds);
        _hasLoadedOnce = true;
      } else {
        _selectedIds.removeWhere((id) => !availableIds.contains(id));
      }

      _errorMessage = null;
    } on CartFailure catch (e) {
      if (_items.isEmpty) {
        _errorMessage = e.message;
      } else {
        _actionErrorMessage = e.message;
      }
    } catch (_) {
      const fallback =
          'Terjadi kesalahan saat memuat keranjang belanja. Silakan coba lagi.';
      if (_items.isEmpty) {
        _errorMessage = fallback;
      } else {
        _actionErrorMessage = fallback;
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Adds or increments a product in `public.cart_items` and refreshes state.
  Future<bool> addProductToCart({
    required String productId,
    int quantity = 1,
    int? agreedPrice,
  }) async {
    _actionErrorMessage = null;
    try {
      final item = await _repository.upsertCartItem(
        productId: productId,
        quantity: quantity,
        agreedPrice: agreedPrice,
      );
      final idx = _items.indexWhere((existing) => existing.id == item.id);
      if (idx >= 0) {
        _items[idx] = item;
      } else {
        _items.insert(0, item);
      }
      if (item.isAvailable) {
        _selectedIds.add(item.id);
      }
      _safeNotify();
      return true;
    } on CartFailure catch (e) {
      _actionErrorMessage = e.message;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage =
          'Gagal menambahkan barang ke keranjang. Silakan coba lagi.';
      _safeNotify();
      return false;
    }
  }

  /// Toggles the checkbox state of a single cart item.
  void toggleItemSelection(String cartItemId) {
    final index = _items.indexWhere((item) => item.id == cartItemId);
    if (index < 0 || !_items[index].isAvailable) return;

    if (_selectedIds.contains(cartItemId)) {
      _selectedIds.remove(cartItemId);
    } else {
      _selectedIds.add(cartItemId);
    }
    _safeNotify();
  }

  /// Selects or deselects all available items via the "Pilih Semua" checkbox.
  void toggleSelectAll(bool selectAll) {
    _selectedIds.clear();
    if (selectAll) {
      for (final item in selectableItems) {
        _selectedIds.add(item.id);
      }
    }
    _safeNotify();
  }

  /// Increments quantity of [item] by 1, up to available product stock.
  Future<bool> incrementQuantity(CartItem item) async {
    if (!item.isAvailable || isItemBusy(item.id)) return false;
    if (item.quantity >= item.maxQuantity) {
      _actionErrorMessage =
          'Stok "${item.product.title}" hanya tersedia ${item.maxQuantity} buah.';
      _safeNotify();
      return false;
    }
    return _updateQuantity(item, item.quantity + 1);
  }

  /// Decrements quantity of [item] by 1, down to minimum 1.
  Future<bool> decrementQuantity(CartItem item) async {
    if (!item.isAvailable || isItemBusy(item.id)) return false;
    if (item.quantity <= 1) return false;
    return _updateQuantity(item, item.quantity - 1);
  }

  Future<bool> _updateQuantity(CartItem item, int newQuantity) async {
    _updatingItemIds.add(item.id);
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.updateItemQuantity(
        cartItemId: item.id,
        quantity: newQuantity,
      );
      final idx = _items.indexWhere((existing) => existing.id == item.id);
      if (idx >= 0) {
        _items[idx] = updated;
      }
      _updatingItemIds.remove(item.id);
      _safeNotify();
      return true;
    } on CartFailure catch (e) {
      _actionErrorMessage = e.message;
      _updatingItemIds.remove(item.id);
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal memperbarui jumlah barang. Silakan coba lagi.';
      _updatingItemIds.remove(item.id);
      _safeNotify();
      return false;
    }
  }

  /// Removes a single item from the cart.
  Future<bool> removeItem(String cartItemId) async {
    if (isItemBusy(cartItemId)) return false;

    _updatingItemIds.add(cartItemId);
    _actionErrorMessage = null;
    _safeNotify();

    try {
      await _repository.removeCartItem(cartItemId);
      _items.removeWhere((item) => item.id == cartItemId);
      _selectedIds.remove(cartItemId);
      _updatingItemIds.remove(cartItemId);
      _safeNotify();
      return true;
    } on CartFailure catch (e) {
      _actionErrorMessage = e.message;
      _updatingItemIds.remove(cartItemId);
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menghapus barang dari keranjang.';
      _updatingItemIds.remove(cartItemId);
      _safeNotify();
      return false;
    }
  }

  /// Removes all currently checked items from the cart.
  Future<bool> removeSelectedItems() async {
    final idsToRemove = selectedItems.map((item) => item.id).toList();
    if (idsToRemove.isEmpty || _isRemovingSelected) return false;

    _isRemovingSelected = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      await _repository.removeCartItems(idsToRemove);
      final removedSet = idsToRemove.toSet();
      _items.removeWhere((item) => removedSet.contains(item.id));
      _selectedIds.removeAll(removedSet);
      _isRemovingSelected = false;
      _safeNotify();
      return true;
    } on CartFailure catch (e) {
      _actionErrorMessage = e.message;
      _isRemovingSelected = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menghapus barang terpilih dari keranjang.';
      _isRemovingSelected = false;
      _safeNotify();
      return false;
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
