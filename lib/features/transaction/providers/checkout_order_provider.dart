import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/order_repository.dart';
import '../data/rajaongkir_shipping_service.dart';
import '../models/cart_models.dart';
import '../models/order_models.dart';

/// Payment method available at checkout.
enum CheckoutPaymentMethod {
  midtrans('Midtrans (QRIS / Virtual Account)', 'Bayar instan via Midtrans'),
  userWallet('Saldo Dompet User', 'Potong langsung saldo PrelovePay Anda');

  const CheckoutPaymentMethod(this.label, this.subtitle);

  final String label;
  final String subtitle;
}

/// State management for Screen 9 (Checkout & Riwayat Pesanan).
///
/// Follows unidirectional architecture:
/// `CheckoutOrderScreen -> CheckoutOrderProvider -> OrderRepository + RajaOngkirShippingService`.
class CheckoutOrderProvider extends ChangeNotifier {
  CheckoutOrderProvider({
    OrderRepository? repository,
    RajaOngkirShippingService? shippingService,
    List<CourierOption>? availableCouriers,
    this.serviceFeeRate = CartPriceSummary.defaultServiceFeeRate,
    this.taxRate = CartPriceSummary.defaultTaxRate,
  })  : _repository = repository ?? OrderRepository(),
        _shippingService = shippingService ?? RajaOngkirShippingService(),
        _availableCouriers = List<CourierOption>.from(
          availableCouriers ?? CourierOption.defaults,
        ) {
    if (_availableCouriers.isNotEmpty) {
      _selectedCourier = _availableCouriers.first;
    }
  }

  final OrderRepository _repository;
  final RajaOngkirShippingService _shippingService;
  List<CourierOption> _availableCouriers;
  final double serviceFeeRate;
  final double taxRate;

  final List<CartItem> _checkoutItems = [];
  final List<ShippingAddressOption> _addresses = [];
  final List<OrderRecord> _orders = [];

  ShippingAddressOption? _selectedAddress;
  CourierOption? _selectedCourier;
  CheckoutPaymentMethod _paymentMethod = CheckoutPaymentMethod.midtrans;
  OrderStatusFilter _selectedFilter = OrderStatusFilter.all;

  bool _hasPreloadedCheckoutItems = false;
  bool _isLoadingCheckout = false;
  bool _isCalculatingShipping = false;
  bool _isLiveShippingRate = false;
  bool _isSubmittingOrder = false;
  bool _isLoadingOrders = false;
  String? _updatingOrderId;

  String? _checkoutErrorMessage;
  String? _ordersErrorMessage;
  String? _actionErrorMessage;
  String? _shippingStatusMessage;
  bool _disposed = false;

  UnmodifiableListView<CartItem> get checkoutItems =>
      UnmodifiableListView(_checkoutItems);
  UnmodifiableListView<ShippingAddressOption> get addresses =>
      UnmodifiableListView(_addresses);
  List<CourierOption> get availableCouriers => _availableCouriers;
  UnmodifiableListView<OrderRecord> get orders => UnmodifiableListView(_orders);

  ShippingAddressOption? get selectedAddress => _selectedAddress;
  CourierOption? get selectedCourier => _selectedCourier;
  CheckoutPaymentMethod get paymentMethod => _paymentMethod;
  OrderStatusFilter get selectedFilter => _selectedFilter;

  bool get isLoadingCheckout => _isLoadingCheckout;
  bool get isCalculatingShipping => _isCalculatingShipping;
  bool get isLiveShippingRate => _isLiveShippingRate;
  bool get isSubmittingOrder => _isSubmittingOrder;
  bool get isLoadingOrders => _isLoadingOrders;
  String? get updatingOrderId => _updatingOrderId;

  String? get checkoutErrorMessage => _checkoutErrorMessage;
  String? get ordersErrorMessage => _ordersErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get shippingStatusMessage => _shippingStatusMessage;

  bool get isCheckoutEmpty =>
      !_isLoadingCheckout &&
      _checkoutErrorMessage == null &&
      _checkoutItems.isEmpty;
  bool get hasCheckoutFatalError =>
      !_isLoadingCheckout &&
      _checkoutErrorMessage != null &&
      _checkoutItems.isEmpty;

  bool get isOrdersEmpty =>
      !_isLoadingOrders && _ordersErrorMessage == null && filteredOrders.isEmpty;
  bool get hasOrdersFatalError =>
      !_isLoadingOrders && _ordersErrorMessage != null && _orders.isEmpty;

  CheckoutCostBreakdown get costBreakdown => CheckoutCostBreakdown.calculate(
        items: _checkoutItems,
        courier: _selectedCourier,
        serviceFeeRate: serviceFeeRate,
        taxRate: taxRate,
      );

  bool get canSubmitOrder =>
      !_isLoadingCheckout &&
      !_isSubmittingOrder &&
      _checkoutItems.isNotEmpty &&
      _selectedAddress != null &&
      _selectedCourier != null;

  /// Orders matching the currently selected [OrderStatusFilter] tab.
  List<OrderRecord> get filteredOrders =>
      _orders.where((order) => _selectedFilter.matches(order)).toList();

  /// Returns number of orders matching a given [filter].
  int countForFilter(OrderStatusFilter filter) {
    if (filter == OrderStatusFilter.all) return _orders.length;
    return _orders.where((order) => filter.matches(order)).length;
  }

  /// Initializes Checkout and Order History data.
  Future<void> initialize({
    List<CartItem>? initialCheckoutItems,
    ShippingAddressOption? initialAddress,
  }) async {
    if (initialCheckoutItems != null) {
      _hasPreloadedCheckoutItems = true;
      _checkoutItems
        ..clear()
        ..addAll(initialCheckoutItems);
    }

    if (initialAddress != null) {
      _upsertAddress(initialAddress, select: true);
    }

    await Future.wait([
      loadCheckoutData(),
      loadOrders(),
    ]);
  }

  /// Loads shipping address from profile and (if not preloaded) checkout items from cart.
  Future<void> loadCheckoutData({bool silent = false}) async {
    if (!silent) {
      _isLoadingCheckout = true;
      _checkoutErrorMessage = null;
      _safeNotify();
    }

    try {
      final profileAddress = await _repository.fetchProfileAddress();
      if (profileAddress != null) {
        _upsertAddress(
          profileAddress,
          select: _selectedAddress == null,
        );
      }

      if (!_hasPreloadedCheckoutItems) {
        final fetchedItems = await _repository.fetchCheckoutCartItems();
        _checkoutItems
          ..clear()
          ..addAll(fetchedItems);
      }

      _checkoutErrorMessage = null;
    } on OrderFailure catch (e) {
      if (_checkoutItems.isEmpty) {
        _checkoutErrorMessage = e.message;
      } else {
        _actionErrorMessage = e.message;
      }
    } catch (_) {
      const fallback =
          'Terjadi kesalahan saat memuat data checkout. Silakan coba lagi.';
      if (_checkoutItems.isEmpty) {
        _checkoutErrorMessage = fallback;
      } else {
        _actionErrorMessage = fallback;
      }
    } finally {
      _isLoadingCheckout = false;
      _safeNotify();
    }

    await refreshShippingRates();
  }

  /// Calculates shipping rates via RajaOngkir (Komerce) based on seller origin
  /// city and selected buyer destination city.
  Future<void> refreshShippingRates() async {
    if (_checkoutItems.isEmpty || _selectedAddress == null) return;

    final originCity = _checkoutItems
        .map((item) => item.product.city.trim())
        .firstWhere((c) => c.isNotEmpty, orElse: () => '');
    final destinationCity = _selectedAddress!.city.trim();

    if (originCity.isEmpty || destinationCity.isEmpty) return;

    _isCalculatingShipping = true;
    _safeNotify();

    final result = await _shippingService.calculateShippingRates(
      originCity: originCity,
      destinationCity: destinationCity,
    );

    _availableCouriers = result.couriers;
    _isLiveShippingRate = result.isLiveRate;
    _shippingStatusMessage = result.statusMessage;

    if (_availableCouriers.isNotEmpty) {
      final prevCode = _selectedCourier?.code;
      _selectedCourier = _availableCouriers.firstWhere(
        (c) => c.code == prevCode,
        orElse: () => _availableCouriers.first,
      );
    }

    _isCalculatingShipping = false;
    _safeNotify();
  }

  /// Loads order history from Supabase `public.orders`.
  Future<void> loadOrders({bool silent = false}) async {
    if (!silent) {
      _isLoadingOrders = true;
      _ordersErrorMessage = null;
      _safeNotify();
    }

    try {
      final fetchedOrders = await _repository.fetchOrderHistory();
      _orders
        ..clear()
        ..addAll(fetchedOrders);
      _ordersErrorMessage = null;
    } on OrderFailure catch (e) {
      if (_orders.isEmpty) {
        _ordersErrorMessage = e.message;
      } else {
        _actionErrorMessage = e.message;
      }
    } catch (_) {
      const fallback =
          'Terjadi kesalahan saat memuat riwayat pesanan. Silakan coba lagi.';
      if (_orders.isEmpty) {
        _ordersErrorMessage = fallback;
      } else {
        _actionErrorMessage = fallback;
      }
    } finally {
      _isLoadingOrders = false;
      _safeNotify();
    }
  }

  /// Selects an existing shipping address option.
  void selectAddress(ShippingAddressOption address) {
    _selectedAddress = address;
    _actionErrorMessage = null;
    _safeNotify();
    refreshShippingRates();
  }

  /// Adds (and selects) a new manual shipping address.
  void addCustomAddress({
    required String label,
    required String recipientName,
    required String phone,
    required String address,
    required String city,
  }) {
    final option = ShippingAddressOption(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      label: label.trim().isNotEmpty ? label.trim() : 'Alamat Pengiriman',
      recipientName: recipientName.trim(),
      phone: phone.trim(),
      address: address.trim(),
      city: city.trim(),
    );
    _upsertAddress(option, select: true);
    _actionErrorMessage = null;
    _safeNotify();
    refreshShippingRates();
  }

  /// Selects a shipping courier (`JNE`, `J&T`, `SiCepat`).
  void selectCourier(CourierOption courier) {
    _selectedCourier = courier;
    _actionErrorMessage = null;
    _safeNotify();
  }

  /// Selects checkout payment method (`Midtrans` or `Dompet User`).
  void selectPaymentMethod(CheckoutPaymentMethod method) {
    if (_paymentMethod == method) return;
    _paymentMethod = method;
    _actionErrorMessage = null;
    _safeNotify();
  }

  /// Changes the active filter tab on Riwayat Pesanan.
  void setFilter(OrderStatusFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    _safeNotify();
  }

  /// Persists checkout orders to Supabase `public.orders`.
  ///
  /// Returns the created [OrderRecord] list on success, or `null` on failure.
  Future<List<OrderRecord>?> submitOrder({
    OrderStatus initialStatus = OrderStatus.packed,
  }) async {
    if (_isSubmittingOrder) return null;

    if (_checkoutItems.isEmpty) {
      _actionErrorMessage = 'Tidak ada barang yang dapat di-checkout.';
      _safeNotify();
      return null;
    }

    final address = _selectedAddress;
    if (address == null || address.formattedFullAddress.trim().isEmpty) {
      _actionErrorMessage =
          'Silakan pilih atau tambahkan alamat pengiriman terlebih dahulu.';
      _safeNotify();
      return null;
    }

    final courier = _selectedCourier;
    if (courier == null) {
      _actionErrorMessage = 'Silakan pilih kurir pengiriman terlebih dahulu.';
      _safeNotify();
      return null;
    }

    _isSubmittingOrder = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.createOrders(
        items: List<CartItem>.from(_checkoutItems),
        courier: courier,
        shippingAddress: address.formattedFullAddress,
        initialStatus: initialStatus,
        serviceFeeRate: serviceFeeRate,
        taxRate: taxRate,
      );

      _orders.insertAll(0, created);
      _ordersErrorMessage = null;
      _checkoutItems.clear();
      _selectedFilter = OrderStatusFilter.all;
      _isSubmittingOrder = false;
      _safeNotify();
      return created;
    } on OrderFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSubmittingOrder = false;
      _safeNotify();
      return null;
    } catch (_) {
      _actionErrorMessage = 'Gagal membuat pesanan. Silakan coba lagi.';
      _isSubmittingOrder = false;
      _safeNotify();
      return null;
    }
  }

  /// Updates an order's status in Supabase `public.orders`.
  Future<bool> updateOrderStatus({
    required OrderRecord order,
    required OrderStatus newStatus,
  }) async {
    if (_updatingOrderId != null) return false;

    _updatingOrderId = order.id;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.updateOrderStatus(
        orderId: order.id,
        status: newStatus,
      );
      final idx = _orders.indexWhere((existing) => existing.id == order.id);
      if (idx >= 0) {
        _orders[idx] = updated;
      }
      _updatingOrderId = null;
      _safeNotify();
      return true;
    } on OrderFailure catch (e) {
      _actionErrorMessage = e.message;
      _updatingOrderId = null;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage =
          'Gagal memperbarui status pesanan. Silakan coba lagi.';
      _updatingOrderId = null;
      _safeNotify();
      return false;
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void _upsertAddress(ShippingAddressOption option, {bool select = false}) {
    final existingIdx = _addresses.indexWhere((a) => a.id == option.id);
    if (existingIdx >= 0) {
      _addresses[existingIdx] = option;
    } else {
      _addresses.add(option);
    }
    if (select || _selectedAddress?.id == option.id) {
      _selectedAddress = option;
    }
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
