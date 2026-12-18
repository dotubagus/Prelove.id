import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/seller_order.dart';
import '../models/store_settings.dart';
import '../repositories/seller_order_repository.dart';
import '../repositories/seller_product_repository.dart';

/// State management (`ChangeNotifier`) untuk Screen 12:
/// Pesanan Masuk, Input Resi, dan Pengaturan Kurir & Mode Liburan.
class SellerOrdersProvider extends ChangeNotifier {
  SellerOrdersProvider({
    required this._repository,
  });

  final SellerOrderRepository _repository;

  List<SellerOrder> _orders = const <SellerOrder>[];
  SellerOrderStatus? _statusFilter;
  bool _isLoadingOrders = false;
  String? _ordersErrorMessage;

  SellerStoreSettings _storeSettings = SellerStoreSettings.defaults();
  bool _isLoadingSettings = false;
  bool _isSavingSettings = false;
  String? _settingsErrorMessage;

  String? _actionErrorMessage;
  String? _actionSuccessMessage;
  final Set<String> _processingOrderIds = <String>{};
  bool _isDisposed = false;

  List<SellerOrder> get allOrders => UnmodifiableListView(_orders);

  List<SellerOrder> get filteredOrders {
    if (_statusFilter == null) return UnmodifiableListView(_orders);
    return UnmodifiableListView(
      _orders.where((order) => order.status == _statusFilter),
    );
  }

  SellerOrderStatus? get statusFilter => _statusFilter;
  bool get isLoadingOrders => _isLoadingOrders;
  String? get ordersErrorMessage => _ordersErrorMessage;

  SellerStoreSettings get storeSettings => _storeSettings;
  bool get isLoadingSettings => _isLoadingSettings;
  bool get isSavingSettings => _isSavingSettings;
  String? get settingsErrorMessage => _settingsErrorMessage;

  String? get actionErrorMessage => _actionErrorMessage;
  String? get actionSuccessMessage => _actionSuccessMessage;

  int get totalCount => _orders.length;
  int get pendingCount => countForStatus(SellerOrderStatus.pending);
  int get packedCount => countForStatus(SellerOrderStatus.packed);
  int get shippedCount => countForStatus(SellerOrderStatus.shipped);
  int get completedCount => countForStatus(SellerOrderStatus.completed);
  int get cancelledCount => countForStatus(SellerOrderStatus.cancelled);

  int countForStatus(SellerOrderStatus? status) {
    if (status == null) return _orders.length;
    return _orders.where((order) => order.status == status).length;
  }

  bool isOrderProcessing(String orderId) =>
      _processingOrderIds.contains(orderId);

  void setStatusFilter(SellerOrderStatus? status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _safeNotify();
  }

  void clearActionMessages() {
    _actionErrorMessage = null;
    _actionSuccessMessage = null;
    _safeNotify();
  }

  Future<void> loadInitialData() async {
    await Future.wait<void>(<Future<void>>[
      loadOrders(),
      loadStoreSettings(),
    ]);
  }

  Future<void> loadOrders() async {
    _isLoadingOrders = true;
    _ordersErrorMessage = null;
    _safeNotify();

    try {
      _orders = await _repository.fetchIncomingOrders();
    } on SellerRepositoryException catch (e) {
      _ordersErrorMessage = e.message;
    } catch (_) {
      _ordersErrorMessage = 'Terjadi kesalahan saat memuat pesanan masuk.';
    } finally {
      _isLoadingOrders = false;
      _safeNotify();
    }
  }

  Future<bool> markOrderAsPacked(SellerOrder order) async {
    if (order.status != SellerOrderStatus.pending) {
      _actionErrorMessage =
          'Hanya pesanan berstatus Menunggu yang dapat dikemas.';
      _safeNotify();
      return false;
    }
    if (_processingOrderIds.contains(order.id)) return false;

    _processingOrderIds.add(order.id);
    _actionErrorMessage = null;
    _actionSuccessMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.markOrderAsPacked(order.id);
      final merged = _mergeOrderLookup(existing: order, updated: updated);
      _replaceOrder(merged);
      _actionSuccessMessage =
          'Pesanan ${order.invoiceCode} ditandai sebagai Dikemas.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal memperbarui status pesanan.';
      return false;
    } finally {
      _processingOrderIds.remove(order.id);
      _safeNotify();
    }
  }

  Future<bool> submitTrackingAndShip({
    required SellerOrder order,
    required String trackingNumber,
  }) async {
    final trimmed = trackingNumber.trim();
    if (trimmed.isEmpty) {
      _actionErrorMessage = 'Nomor resi tidak boleh kosong.';
      _safeNotify();
      return false;
    }
    if (trimmed.length < 5) {
      _actionErrorMessage = 'Nomor resi minimal 5 karakter.';
      _safeNotify();
      return false;
    }
    if (order.status != SellerOrderStatus.packed &&
        order.status != SellerOrderStatus.shipped) {
      _actionErrorMessage =
          'Pesanan harus berstatus Dikemas atau Dikirim untuk memperbarui resi.';
      _safeNotify();
      return false;
    }
    if (_processingOrderIds.contains(order.id)) return false;

    _processingOrderIds.add(order.id);
    _actionErrorMessage = null;
    _actionSuccessMessage = null;
    _safeNotify();

    try {
      final wasShipped = order.status == SellerOrderStatus.shipped;
      final updated = await _repository.submitTrackingAndShip(
        orderId: order.id,
        trackingNumber: trimmed,
      );
      final merged = _mergeOrderLookup(existing: order, updated: updated);
      _replaceOrder(merged);
      _actionSuccessMessage = wasShipped
          ? 'Nomor resi pesanan ${order.invoiceCode} berhasil diperbarui.'
          : 'Nomor resi disimpan dan pesanan ${order.invoiceCode} berstatus Dikirim.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengirim nomor resi pengiriman.';
      return false;
    } finally {
      _processingOrderIds.remove(order.id);
      _safeNotify();
    }
  }

  Future<bool> cancelOrder(SellerOrder order) async {
    if (order.status != SellerOrderStatus.pending &&
        order.status != SellerOrderStatus.packed) {
      _actionErrorMessage =
          'Hanya pesanan Menunggu atau Dikemas yang dapat dibatalkan.';
      _safeNotify();
      return false;
    }
    if (_processingOrderIds.contains(order.id)) return false;

    _processingOrderIds.add(order.id);
    _actionErrorMessage = null;
    _actionSuccessMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.cancelOrder(order);
      final merged = _mergeOrderLookup(existing: order, updated: updated);
      _replaceOrder(merged);
      _actionSuccessMessage =
          'Pesanan ${order.invoiceCode} dibatalkan dan dana dikembalikan ke pembeli.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal membatalkan pesanan.';
      return false;
    } finally {
      _processingOrderIds.remove(order.id);
      _safeNotify();
    }
  }

  Future<void> loadStoreSettings() async {
    _isLoadingSettings = true;
    _settingsErrorMessage = null;
    _safeNotify();

    try {
      _storeSettings = await _repository.loadStoreSettings();
    } on SellerRepositoryException catch (e) {
      _settingsErrorMessage = e.message;
    } catch (_) {
      _settingsErrorMessage = 'Gagal memuat pengaturan toko.';
    } finally {
      _isLoadingSettings = false;
      _safeNotify();
    }
  }

  /// Memvalidasi perubahan kurir sebelum menyimpan atau saat toggle di UI.
  bool canToggleCourier(SellerStoreSettings current, String courier, bool nextValue) {
    if (nextValue) return true;
    final activeCount = current.activeCouriers.entries
        .where((entry) => entry.key != courier && entry.value)
        .length;
    return activeCount >= 1;
  }

  Future<bool> saveStoreSettings(SellerStoreSettings settings) async {
    if (settings.activeCourierCount == 0) {
      _actionErrorMessage = 'Minimal 1 kurir toko harus tetap aktif.';
      _safeNotify();
      return false;
    }
    if (_isSavingSettings) return false;

    _isSavingSettings = true;
    _actionErrorMessage = null;
    _actionSuccessMessage = null;
    _settingsErrorMessage = null;
    _safeNotify();

    try {
      _storeSettings = await _repository.saveStoreSettings(settings);
      _actionSuccessMessage = 'Pengaturan kurir & toko berhasil disimpan.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      _settingsErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menyimpan pengaturan toko.';
      return false;
    } finally {
      _isSavingSettings = false;
      _safeNotify();
    }
  }

  SellerOrder _mergeOrderLookup({
    required SellerOrder existing,
    required SellerOrder updated,
  }) {
    return updated.copyWith(
      productTitle: updated.productTitle ?? existing.productTitle,
      productImageUrl: updated.productImageUrl ?? existing.productImageUrl,
      buyerName: updated.buyerName ?? existing.buyerName,
    );
  }

  void _replaceOrder(SellerOrder updated) {
    _orders = _orders
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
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
