import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/cart_models.dart';
import '../models/chat_models.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/cart_summary_panel.dart';

/// Callback triggered when the user proceeds to checkout with selected items.
typedef CartCheckoutCallback = void Function(
  List<CartItem> selectedItems,
  CartPriceSummary priceSummary,
);

/// Screen 8: Keranjang Belanja.
///
/// Follows unidirectional architecture:
/// `CartScreen -> CartProvider -> CartRepository`.
class CartScreen extends StatelessWidget {
  const CartScreen({
    super.key,
    this.provider,
    this.onCheckout,
    this.onExploreCatalog,
  });

  final CartProvider? provider;
  final CartCheckoutCallback? onCheckout;
  final VoidCallback? onExploreCatalog;

  @override
  Widget build(BuildContext context) {
    final existingProvider = provider;
    if (existingProvider != null) {
      return ChangeNotifierProvider<CartProvider>.value(
        value: existingProvider,
        child: _CartScreenView(
          onCheckout: onCheckout,
          onExploreCatalog: onExploreCatalog,
        ),
      );
    }

    return ChangeNotifierProvider<CartProvider>(
      create: (_) => CartProvider(),
      child: _CartScreenView(
        onCheckout: onCheckout,
        onExploreCatalog: onExploreCatalog,
      ),
    );
  }
}

class _CartScreenView extends StatefulWidget {
  const _CartScreenView({
    this.onCheckout,
    this.onExploreCatalog,
  });

  final CartCheckoutCallback? onCheckout;
  final VoidCallback? onExploreCatalog;

  @override
  State<_CartScreenView> createState() => _CartScreenViewState();
}

class _CartScreenViewState extends State<_CartScreenView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CartProvider>().loadCart();
    });
  }

  Future<void> _confirmRemoveItem(CartItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Barang?'),
          content: Text(
            'Hapus "${item.product.title}" dari keranjang belanja Anda?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final removed = await context.read<CartProvider>().removeItem(item.id);
    if (!mounted || !removed) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${item.product.title}" dihapus dari keranjang.'),
        backgroundColor: PreloveColors.textPrimary,
      ),
    );
  }

  Future<void> _confirmRemoveSelected(int selectedCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Barang Terpilih?'),
          content: Text(
            'Hapus $selectedCount barang yang dipilih dari keranjang belanja?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
              ),
              child: const Text('Hapus Semua'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final removed = await context.read<CartProvider>().removeSelectedItems();
    if (!mounted || !removed) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$selectedCount barang dihapus dari keranjang.'),
        backgroundColor: PreloveColors.textPrimary,
      ),
    );
  }

  void _handleCheckout(CartProvider provider) {
    final selected = provider.selectedItems;
    if (selected.isEmpty) return;

    final summary = provider.priceSummary;
    if (widget.onCheckout != null) {
      widget.onCheckout!(selected, summary);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Siap checkout ${summary.selectedItemCount} produk '
          'dengan total ${formatRupiah(summary.totalAmount)}.',
        ),
        backgroundColor: PreloveColors.negoText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final hasItems = !cartProvider.isLoading &&
        !cartProvider.hasFatalError &&
        !cartProvider.isEmpty;

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: PreloveColors.border),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Keranjang Belanja',
              style: TextStyle(
                color: PreloveColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (cartProvider.items.isNotEmpty)
              Text(
                '${cartProvider.items.length} barang di keranjang',
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: cartProvider.isLoading
                ? null
                : () => cartProvider.loadCart(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang keranjang',
          ),
        ],
      ),
      body: Column(
        children: [
          if (hasItems)
            _SelectAllHeader(
              isAllSelected: cartProvider.isAllSelected,
              selectedCount: cartProvider.selectedItems.length,
              totalSelectableCount: cartProvider.selectableItems.length,
              isBusy: cartProvider.isRemovingSelected,
              onToggleSelectAll: (value) =>
                  cartProvider.toggleSelectAll(value ?? false),
              onRemoveSelected: cartProvider.selectedItems.isNotEmpty
                  ? () => _confirmRemoveSelected(
                        cartProvider.selectedItems.length,
                      )
                  : null,
            ),
          if (cartProvider.actionErrorMessage != null)
            _CartActionErrorBanner(
              message: cartProvider.actionErrorMessage!,
              onDismiss: cartProvider.clearActionError,
            ),
          Expanded(
            child: _buildBody(cartProvider),
          ),
          if (hasItems)
            CartSummaryPanel(
              summary: cartProvider.priceSummary,
              isBusy: cartProvider.isRemovingSelected,
              onCheckout: () => _handleCheckout(cartProvider),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(CartProvider cartProvider) {
    // 1. Loading State
    if (cartProvider.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: PreloveColors.primary),
            SizedBox(height: 14),
            Text(
              'Memuat keranjang belanja...',
              style: TextStyle(
                color: PreloveColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    // 2. Error State
    if (cartProvider.hasFatalError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFFDC2626),
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Gagal Memuat Keranjang',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                cartProvider.errorMessage ??
                    'Terjadi kesalahan saat menghubungi server.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => cartProvider.loadCart(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Coba Lagi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Empty State
    if (cartProvider.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: PreloveColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  color: PreloveColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Keranjang Belanja Kosong',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Belum ada produk preloved di keranjang Anda. Yuk temukan fashion favorit dan masukkan ke keranjang.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (widget.onExploreCatalog != null) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: widget.onExploreCatalog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: const Text(
                    'Jelajahi Katalog',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 4. Loaded Cart List
    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => cartProvider.loadCart(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
        itemCount: cartProvider.items.length,
        itemBuilder: (context, index) {
          final item = cartProvider.items[index];
          return CartItemCard(
            item: item,
            isSelected: cartProvider.isSelected(item.id),
            isBusy: cartProvider.isItemBusy(item.id),
            onToggleSelected: (_) => cartProvider.toggleItemSelection(item.id),
            onIncrement: () => cartProvider.incrementQuantity(item),
            onDecrement: () => cartProvider.decrementQuantity(item),
            onRemove: () => _confirmRemoveItem(item),
          );
        },
      ),
    );
  }
}

class _SelectAllHeader extends StatelessWidget {
  const _SelectAllHeader({
    required this.isAllSelected,
    required this.selectedCount,
    required this.totalSelectableCount,
    required this.isBusy,
    required this.onToggleSelectAll,
    required this.onRemoveSelected,
  });

  final bool isAllSelected;
  final int selectedCount;
  final int totalSelectableCount;
  final bool isBusy;
  final ValueChanged<bool?> onToggleSelectAll;
  final VoidCallback? onRemoveSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        color: PreloveColors.background,
        border: Border(
          bottom: BorderSide(color: PreloveColors.border),
        ),
      ),
      child: Row(
        children: [
          Checkbox(
            value: isAllSelected,
            onChanged: (totalSelectableCount == 0 || isBusy)
                ? null
                : onToggleSelectAll,
            activeColor: PreloveColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          Expanded(
            child: InkWell(
              onTap: (totalSelectableCount == 0 || isBusy)
                  ? null
                  : () => onToggleSelectAll(!isAllSelected),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Pilih Semua ($selectedCount/$totalSelectableCount)',
                  style: const TextStyle(
                    color: PreloveColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          if (onRemoveSelected != null)
            TextButton(
              onPressed: isBusy ? null : onRemoveSelected,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Hapus Dipilih',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CartActionErrorBanner extends StatelessWidget {
  const _CartActionErrorBanner({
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
