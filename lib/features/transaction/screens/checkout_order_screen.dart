import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/cart_models.dart';
import '../models/order_models.dart';
import '../providers/checkout_order_provider.dart';
import '../widgets/checkout_tab_view.dart';
import '../widgets/order_history_tab_view.dart';

/// Screen 9: Checkout (alamat pengiriman & kurir JNE/J&T/SiCepat) & Riwayat Pesanan.
///
/// Follows unidirectional architecture:
/// `CheckoutOrderScreen -> CheckoutOrderProvider -> OrderRepository`.
class CheckoutOrderScreen extends StatelessWidget {
  const CheckoutOrderScreen({
    super.key,
    this.initialItems,
    this.initialAddress,
    this.initialTabIndex = 0,
    this.provider,
  });

  final List<CartItem>? initialItems;
  final ShippingAddressOption? initialAddress;
  final int initialTabIndex;
  final CheckoutOrderProvider? provider;

  @override
  Widget build(BuildContext context) {
    final existingProvider = provider;
    if (existingProvider != null) {
      return ChangeNotifierProvider<CheckoutOrderProvider>.value(
        value: existingProvider,
        child: _CheckoutOrderView(
          initialItems: initialItems,
          initialAddress: initialAddress,
          initialTabIndex: initialTabIndex,
        ),
      );
    }

    return ChangeNotifierProvider<CheckoutOrderProvider>(
      create: (_) => CheckoutOrderProvider(),
      child: _CheckoutOrderView(
        initialItems: initialItems,
        initialAddress: initialAddress,
        initialTabIndex: initialTabIndex,
      ),
    );
  }
}

class _CheckoutOrderView extends StatefulWidget {
  const _CheckoutOrderView({
    this.initialItems,
    this.initialAddress,
    required this.initialTabIndex,
  });

  final List<CartItem>? initialItems;
  final ShippingAddressOption? initialAddress;
  final int initialTabIndex;

  @override
  State<_CheckoutOrderView> createState() => _CheckoutOrderViewState();
}

class _CheckoutOrderViewState extends State<_CheckoutOrderView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.initialTabIndex.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: clampedIndex,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CheckoutOrderProvider>().initialize(
            initialCheckoutItems: widget.initialItems,
            initialAddress: widget.initialAddress,
          );
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmitOrder() async {
    final provider = context.read<CheckoutOrderProvider>();
    final createdOrders = await provider.submitOrder();
    if (!mounted || createdOrders == null || createdOrders.isEmpty) return;

    final firstInvoice = createdOrders.first.invoiceCode;
    final message = createdOrders.length == 1
        ? 'Pesanan $firstInvoice berhasil dibuat!'
        : '${createdOrders.length} pesanan berhasil dibuat!';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: PreloveColors.negoText,
      ),
    );

    _tabController.animateTo(1);
  }

  Future<void> _handleMarkCompleted(OrderRecord order) async {
    final ok = await context.read<CheckoutOrderProvider>().updateOrderStatus(
          order: order,
          newStatus: OrderStatus.completed,
        );
    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pesanan ${order.invoiceCode} ditandai selesai.'),
        backgroundColor: PreloveColors.negoText,
      ),
    );
  }

  Future<void> _handleCancelOrder(OrderRecord order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan Pesanan?'),
          content: Text(
            'Apakah Anda yakin ingin membatalkan pesanan ${order.invoiceCode}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
              ),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final ok = await context.read<CheckoutOrderProvider>().updateOrderStatus(
          order: order,
          newStatus: OrderStatus.cancelled,
        );
    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pesanan ${order.invoiceCode} dibatalkan.'),
        backgroundColor: PreloveColors.textPrimary,
      ),
    );
  }

  void _refreshActiveTab() {
    final provider = context.read<CheckoutOrderProvider>();
    if (_tabController.index == 0) {
      provider.loadCheckoutData();
    } else {
      provider.loadOrders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CheckoutOrderProvider>();

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Checkout & Pesanan',
          style: TextStyle(
            color: PreloveColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: (provider.isLoadingCheckout || provider.isLoadingOrders)
                ? null
                : _refreshActiveTab,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: PreloveColors.primary,
          unselectedLabelColor: PreloveColors.textSecondary,
          indicatorColor: PreloveColors.primary,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          tabs: const [
            Tab(text: 'Checkout'),
            Tab(text: 'Riwayat Pesanan'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (provider.actionErrorMessage != null)
            _CheckoutActionErrorBanner(
              message: provider.actionErrorMessage!,
              onDismiss: provider.clearActionError,
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                CheckoutTabView(
                  provider: provider,
                  onSubmitOrder: _handleSubmitOrder,
                  onOpenOrdersTab: () => _tabController.animateTo(1),
                ),
                OrderHistoryTabView(
                  provider: provider,
                  onMarkCompleted: _handleMarkCompleted,
                  onCancelOrder: _handleCancelOrder,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutActionErrorBanner extends StatelessWidget {
  const _CheckoutActionErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFEF2F2),
        border: Border(
          bottom: BorderSide(color: Color(0xFFFECACA)),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: Color(0xFF991B1B),
            ),
            tooltip: 'Tutup pesan error',
          ),
        ],
      ),
    );
  }
}
