import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../catalog/providers/catalog_provider.dart';
import '../../../models/product.dart';
import '../models/seller_product.dart';
import '../providers/seller_catalog_provider.dart';
import '../repositories/seller_product_repository.dart';
import '../widgets/seller_product_card.dart';
import 'seller_orders_screen.dart';
import 'seller_product_form_screen.dart';
import 'seller_verification_screen.dart';

/// Screen 10: Dashboard Katalog Toko (CRUD + RLS).
/// Mengikuti alur satu arah: Screen -> Provider -> Repository.
class SellerCatalogScreen extends StatelessWidget {
  const SellerCatalogScreen({
    super.key,
    this.provider,
    this.repository,
    this.onAddProductTap,
    this.onEditProductTap,
    this.onOrdersTap,
    this.onVerificationTap,
  });

  final SellerCatalogProvider? provider;
  final SellerProductRepository? repository;
  final VoidCallback? onAddProductTap;
  final ValueChanged<SellerProduct>? onEditProductTap;
  final VoidCallback? onOrdersTap;
  final VoidCallback? onVerificationTap;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<SellerCatalogProvider>.value(
        value: provider!,
        child: _SellerCatalogView(
          onAddProductTap: onAddProductTap,
          onEditProductTap: onEditProductTap,
          onOrdersTap: onOrdersTap,
          onVerificationTap: onVerificationTap,
        ),
      );
    }

    SellerCatalogProvider? existingProvider;
    try {
      existingProvider =
          Provider.of<SellerCatalogProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return _SellerCatalogView(
        onAddProductTap: onAddProductTap,
        onEditProductTap: onEditProductTap,
        onOrdersTap: onOrdersTap,
        onVerificationTap: onVerificationTap,
      );
    }

    return ChangeNotifierProvider<SellerCatalogProvider>(
      create: (_) => SellerCatalogProvider(
        repository: repository ?? SupabaseSellerProductRepository(),
      )..loadProducts(),
      child: _SellerCatalogView(
        onAddProductTap: onAddProductTap,
        onEditProductTap: onEditProductTap,
        onOrdersTap: onOrdersTap,
        onVerificationTap: onVerificationTap,
      ),
    );
  }
}

class _SellerCatalogView extends StatelessWidget {
  const _SellerCatalogView({
    this.onAddProductTap,
    this.onEditProductTap,
    this.onOrdersTap,
    this.onVerificationTap,
  });

  final VoidCallback? onAddProductTap;
  final ValueChanged<SellerProduct>? onEditProductTap;
  final VoidCallback? onOrdersTap;
  final VoidCallback? onVerificationTap;

  void _refreshGlobalCatalog(BuildContext context) {
    try {
      context.read<CatalogProvider?>()?.refreshProducts();
    } on ProviderNotFoundException {
      // Standalone seller screen in unit tests may not have CatalogProvider.
    }
  }

  Future<void> _openOrdersScreen(BuildContext context) async {
    if (onOrdersTap != null) {
      onOrdersTap!();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const SellerOrdersScreen(),
      ),
    );
    if (context.mounted) {
      _refreshGlobalCatalog(context);
    }
  }

  void _openVerificationScreen(BuildContext context) {
    if (onVerificationTap != null) {
      onVerificationTap!();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const SellerVerificationScreen(),
      ),
    );
  }

  Future<void> _openProductForm(
    BuildContext context,
    SellerCatalogProvider provider, {
    SellerProduct? product,
  }) async {
    if (product == null && onAddProductTap != null) {
      onAddProductTap!();
      return;
    }
    if (product != null && onEditProductTap != null) {
      onEditProductTap!(product);
      return;
    }

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SellerProductFormScreen(initialProduct: product),
      ),
    );

    if (changed == true && context.mounted) {
      await provider.loadProducts();
      if (context.mounted) {
        _refreshGlobalCatalog(context);
      }
    }
  }

  Future<void> _handleToggleStatus(
    BuildContext context,
    SellerCatalogProvider provider,
    SellerProduct product,
  ) async {
    final targetLabel = product.isActive ? 'dinonaktifkan' : 'diaktifkan';
    final success = await provider.toggleProductStatus(product);
    if (!context.mounted) return;

    if (success) {
      _refreshGlobalCatalog(context);
      _showSnackBar(
        context,
        'Produk "${product.title}" berhasil $targetLabel.',
      );
    } else {
      _showSnackBar(
        context,
        provider.actionErrorMessage ?? 'Gagal mengubah status produk.',
        isError: true,
      );
      provider.clearActionError();
    }
  }

  Future<void> _handleDeleteProduct(
    BuildContext context,
    SellerCatalogProvider provider,
    SellerProduct product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Hapus Produk?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        content: Text(
          'Produk "${product.title}" akan dihapus secara permanen dari katalog toko Anda. Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await provider.deleteProduct(product.id);
    if (!context.mounted) return;

    if (success) {
      _refreshGlobalCatalog(context);
      _showSnackBar(context, 'Produk "${product.title}" berhasil dihapus.');
    } else {
      _showSnackBar(
        context,
        provider.actionErrorMessage ?? 'Gagal menghapus produk.',
        isError: true,
      );
      provider.clearActionError();
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFDC2626) : null,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SellerCatalogProvider>(
      builder: (context, provider, _) {
        final filtered = provider.filteredProducts;

        return Scaffold(
          backgroundColor: PreloveColors.surfaceSubtle,
          appBar: AppBar(
            backgroundColor: PreloveColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              'Katalog Toko',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Verifikasi Seller',
                onPressed: () => _openVerificationScreen(context),
                icon: const Icon(
                  Icons.verified_user_outlined,
                  color: PreloveColors.textPrimary,
                ),
              ),
              IconButton(
                tooltip: 'Pesanan Masuk & Kurir',
                onPressed: () => _openOrdersScreen(context),
                icon: const Icon(
                  Icons.receipt_long_outlined,
                  color: PreloveColors.textPrimary,
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: provider.isLoading ? null : provider.loadProducts,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: PreloveColors.textPrimary,
                ),
              ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(color: PreloveColors.border, height: 1),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openProductForm(context, provider),
            backgroundColor: PreloveColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Tambah Produk',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: SafeArea(
            child: _buildBody(context, provider, filtered),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    SellerCatalogProvider provider,
    List<SellerProduct> filtered,
  ) {
    if (provider.isLoading && provider.allProducts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Memuat katalog toko...',
                style: TextStyle(
                  fontSize: 13.5,
                  color: PreloveColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.errorMessage != null && provider.allProducts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Katalog',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PreloveColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: PreloveColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: provider.loadProducts,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (provider.isLoading)
          const LinearProgressIndicator(
            minHeight: 2,
            color: PreloveColors.primary,
            backgroundColor: PreloveColors.primaryLight,
          ),
        _SummaryAndFilterBar(provider: provider),
        if (provider.errorMessage != null)
          _InlineErrorBanner(
            message: provider.errorMessage!,
            onRetry: provider.loadProducts,
          ),
        Expanded(
          child: RefreshIndicator(
            color: PreloveColors.primary,
            onRefresh: provider.loadProducts,
            child: provider.allProducts.isEmpty
                ? _EmptyScrollableState(
                    icon: Icons.storefront_outlined,
                    title: 'Belum ada produk di toko',
                    subtitle:
                        'Produk yang Anda unggah akan tampil di sini agar mudah diaktifkan, dinonaktifkan, atau dihapus.',
                    actionLabel: 'Tambah Produk',
                    onAction: () => _openProductForm(context, provider),
                  )
                : filtered.isEmpty
                    ? _EmptyScrollableState(
                        icon: Icons.filter_list_off_rounded,
                        title: 'Tidak ada produk pada filter ini',
                        subtitle:
                            'Coba pilih status lain atau tampilkan seluruh katalog toko Anda.',
                        actionLabel: 'Tampilkan Semua',
                        onAction: () => provider.setStatusFilter(null),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final product = filtered[index];
                          return SellerProductCard(
                            product: product,
                            isProcessing:
                                provider.isProductProcessing(product.id),
                            onToggleStatus: () => _handleToggleStatus(
                              context,
                              provider,
                              product,
                            ),
                            onEditTap: () => _openProductForm(
                              context,
                              provider,
                              product: product,
                            ),
                            onDeleteTap: () => _handleDeleteProduct(
                              context,
                              provider,
                              product,
                            ),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}

class _SummaryAndFilterBar extends StatelessWidget {
  const _SummaryAndFilterBar({required this.provider});

  final SellerCatalogProvider provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatBox(label: 'Total', count: provider.totalCount),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Aktif',
                count: provider.activeCount,
                accentColor: PreloveColors.negoText,
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Nonaktif',
                count: provider.inactiveCount,
                accentColor: const Color(0xFFB45309),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Terjual',
                count: provider.soldCount,
                accentColor: PreloveColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipItem(
                  label: 'Semua (${provider.totalCount})',
                  selected: provider.statusFilter == null,
                  onTap: () => provider.setStatusFilter(null),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'Aktif (${provider.activeCount})',
                  selected: provider.statusFilter == SellerProductStatus.active,
                  onTap: () =>
                      provider.setStatusFilter(SellerProductStatus.active),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'Nonaktif (${provider.inactiveCount})',
                  selected:
                      provider.statusFilter == SellerProductStatus.inactive,
                  onTap: () =>
                      provider.setStatusFilter(SellerProductStatus.inactive),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'Terjual (${provider.soldCount})',
                  selected: provider.statusFilter == SellerProductStatus.sold,
                  onTap: () =>
                      provider.setStatusFilter(SellerProductStatus.sold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.count,
    this.accentColor = PreloveColors.textPrimary,
  });

  final String label;
  final int count;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: PreloveColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PreloveColors.border),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: PreloveColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? PreloveColors.primary : PreloveColors.textSecondary,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: PreloveColors.primaryLight,
      backgroundColor: PreloveColors.surfaceSubtle,
      side: BorderSide(
        color: selected ? PreloveColors.primary : PreloveColors.border,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEE2E2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: Color(0xFFB91C1C),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF991B1B),
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF991B1B),
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyScrollableState extends StatelessWidget {
  const _EmptyScrollableState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      children: [
        Icon(icon, size: 52, color: PreloveColors.textMuted),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              foregroundColor: PreloveColors.primary,
              side: const BorderSide(color: PreloveColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(actionLabel),
          ),
        ),
      ],
    );
  }
}
