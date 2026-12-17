import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/admin_dashboard_models.dart';
import '../models/product_model.dart';
import '../providers/admin_catalog_provider.dart';
import '../providers/catalog_provider.dart';
import '../repositories/catalog_repository.dart';

/// Screen 15 (T15): Dasbor Admin & Kelola Produk Pasar.
///
/// Membutuhkan [AdminCatalogProvider] yang sudah disediakan pada widget tree.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminCatalogProvider>().initialize();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.redAccent : null,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _handleToggleStatus(ProductModel product) async {
    try {
      final updated = await context
          .read<AdminCatalogProvider>()
          .toggleProductActiveStatus(product);
      final label = formatProductStatusLabel(updated.status).toLowerCase();
      _showSnackBar('Produk "${updated.title}" kini berstatus $label.');
    } on CatalogRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal memperbarui status produk.', isError: true);
    }
  }

  Future<void> _confirmAndDeleteProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Hapus Produk?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Produk "${product.title}" akan dihapus secara permanen dari pasar. '
            'Tindakan ini tidak dapat dibatalkan.',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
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
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<AdminCatalogProvider>().deleteProduct(product);
      _showSnackBar('Produk "${product.title}" berhasil dihapus.');
    } on CatalogRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal menghapus produk.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminCatalogProvider>(
      builder: (context, provider, _) {
        if (provider.isCheckingAccess || !provider.hasCheckedAccess) {
          return _buildSimpleScaffold(
            body: const Center(
              child: _LoadingView(message: 'Memeriksa akses admin...'),
            ),
          );
        }

        if (provider.accessErrorMessage != null) {
          return _buildSimpleScaffold(
            body: Center(
              child: _AdminStateMessage(
                icon: Icons.cloud_off_rounded,
                title: 'Gagal memverifikasi akses',
                description: provider.accessErrorMessage!,
                actionLabel: 'Coba Lagi',
                onAction: provider.initialize,
              ),
            ),
          );
        }

        if (!provider.isAdmin) {
          return _buildSimpleScaffold(
            body: Center(
              child: _AdminStateMessage(
                icon: Icons.lock_outline_rounded,
                title: 'Akses Khusus Admin',
                description:
                    'Maaf, halaman Dasbor Admin hanya dapat diakses oleh akun '
                    'dengan peran admin.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: PreloveColors.background,
            appBar: AppBar(
              backgroundColor: PreloveColors.background,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              foregroundColor: PreloveColors.textPrimary,
              title: const Text(
                'Dasbor Admin',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: PreloveColors.textPrimary,
                ),
              ),
              bottom: const TabBar(
                labelColor: PreloveColors.primary,
                unselectedLabelColor: PreloveColors.textSecondary,
                indicatorColor: PreloveColors.primary,
                indicatorWeight: 2.5,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                tabs: [
                  Tab(text: 'Dasbor Analitik'),
                  Tab(text: 'Kelola Produk Pasar'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _AnalyticsTab(provider: provider),
                _ManageProductsTab(
                  provider: provider,
                  searchController: _searchController,
                  onToggleStatus: _handleToggleStatus,
                  onDeleteProduct: _confirmAndDeleteProduct,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSimpleScaffold({required Widget body}) {
    return Scaffold(
      backgroundColor: PreloveColors.background,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: PreloveColors.textPrimary,
        title: const Text(
          'Dasbor Admin',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: PreloveColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: body,
    );
  }
}

class _AnalyticsTab extends StatelessWidget {
  const _AnalyticsTab({required this.provider});

  final AdminCatalogProvider provider;

  @override
  Widget build(BuildContext context) {
    if (provider.isDashboardLoading ||
        provider.dashboardStatus == CatalogStatus.initial) {
      return const Center(
        child: _LoadingView(message: 'Memuat data analitik...'),
      );
    }

    if (provider.hasDashboardError) {
      return Center(
        child: _AdminStateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat dasbor analitik',
          description: provider.dashboardErrorMessage ??
              'Terjadi kendala saat mengambil data statistik.',
          actionLabel: 'Coba Lagi',
          onAction: provider.loadDashboard,
        ),
      );
    }

    final stats = provider.stats;
    final recentOrders = provider.recentOrders;

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: provider.loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Ringkasan Platform',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: PreloveColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.38,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _StatCard(
                label: 'Total User Aktif',
                value: '${stats.totalUsers}',
                icon: Icons.people_outline_rounded,
                accentColor: const Color(0xFF2563EB),
                backgroundColor: const Color(0xFFEFF6FF),
              ),
              _StatCard(
                label: 'Total Produk Aktif',
                value: '${stats.totalActiveProducts}',
                icon: Icons.checkroom_outlined,
                accentColor: PreloveColors.primary,
                backgroundColor: PreloveColors.primaryLight,
              ),
              _StatCard(
                label: 'Total Transaksi',
                value: '${stats.totalTransactions}',
                icon: Icons.receipt_long_outlined,
                accentColor: const Color(0xFF7C3AED),
                backgroundColor: const Color(0xFFF5F3FF),
              ),
              _StatCard(
                label: 'Pendapatan Platform',
                value: stats.formattedRevenue,
                icon: Icons.payments_outlined,
                accentColor: PreloveColors.negoText,
                backgroundColor: PreloveColors.negoBg,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '10 Transaksi Terbaru',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: PreloveColors.textPrimary,
                ),
              ),
              Text(
                '${recentOrders.length} data',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: PreloveColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (recentOrders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              decoration: BoxDecoration(
                color: PreloveColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PreloveColors.border),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 40,
                    color: PreloveColors.textMuted,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Belum ada transaksi',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Daftar transaksi terbaru akan muncul di sini setelah ada pesanan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: PreloveColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PreloveColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    color: PreloveColors.surfaceSubtle,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            'No. Order',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Total Harga',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Status',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < recentOrders.length; i++) ...[
                    if (i > 0)
                      const Divider(color: PreloveColors.border, height: 1),
                    _RecentOrderRow(order: recentOrders[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: accentColor),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: PreloveColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrderRow extends StatelessWidget {
  const _RecentOrderRow({required this.order});

  final AdminRecentOrder order;

  @override
  Widget build(BuildContext context) {
    final badgeStyle = _orderBadgeStyle(order.status);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              order.invoiceCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              order.formattedTotal,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeStyle.background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  formatOrderStatusLabel(order.status),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeStyle.foreground,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageProductsTab extends StatelessWidget {
  const _ManageProductsTab({
    required this.provider,
    required this.searchController,
    required this.onToggleStatus,
    required this.onDeleteProduct,
  });

  final AdminCatalogProvider provider;
  final TextEditingController searchController;
  final ValueChanged<ProductModel> onToggleStatus;
  final ValueChanged<ProductModel> onDeleteProduct;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: PreloveColors.surfaceSubtle.withValues(alpha: 0.6),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: searchController,
                builder: (context, value, _) {
                  return TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (query) =>
                        provider.applyProductFilters(query: query),
                    style: const TextStyle(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Cari nama produk...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: PreloveColors.textMuted,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: PreloveColors.textMuted,
                      ),
                      suffixIcon: value.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                searchController.clear();
                                provider.applyProductFilters(query: '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: PreloveColors.textSecondary,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: PreloveColors.background,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: PreloveColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: PreloveColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: PreloveColors.primary,
                          width: 1.2,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _AdminFilterChip(
                      label: 'Semua Kategori',
                      selected: provider.selectedCategoryId == null,
                      onSelected: () => provider.applyProductFilters(
                        categoryId: null,
                        updateCategory: true,
                      ),
                    ),
                    ...catalogCategories.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _AdminFilterChip(
                          label: category.label,
                          selected: provider.selectedCategoryId == category.id,
                          onSelected: () => provider.applyProductFilters(
                            categoryId: category.id,
                            updateCategory: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _AdminFilterChip(
                      label: 'Semua Status',
                      selected: provider.selectedStatus == null,
                      onSelected: () => provider.applyProductFilters(
                        status: null,
                        updateStatus: true,
                      ),
                    ),
                    ...catalogProductStatuses.map(
                      (status) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _AdminFilterChip(
                          label: formatProductStatusLabel(status),
                          selected: provider.selectedStatus == status,
                          onSelected: () => provider.applyProductFilters(
                            status: status,
                            updateStatus: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.hasActiveFilters) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${provider.products.length} produk ditemukan',
                      style: const TextStyle(
                        fontSize: 12,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        searchController.clear();
                        provider.resetProductFilters();
                      },
                      child: const Text(
                        'Reset Filter',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: PreloveColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const Divider(color: PreloveColors.border, height: 1),
        Expanded(child: _buildProductList()),
      ],
    );
  }

  Widget _buildProductList() {
    if (provider.isProductsLoading ||
        provider.productsStatus == CatalogStatus.initial) {
      return const Center(
        child: _LoadingView(message: 'Memuat daftar produk pasar...'),
      );
    }

    if (provider.hasProductsError) {
      return Center(
        child: _AdminStateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat produk pasar',
          description: provider.productsErrorMessage ??
              'Terjadi kendala saat mengambil daftar produk.',
          actionLabel: 'Coba Lagi',
          onAction: provider.loadProducts,
        ),
      );
    }

    if (provider.isProductsEmpty) {
      return Center(
        child: _AdminStateMessage(
          icon: Icons.inventory_2_outlined,
          title: 'Produk tidak ditemukan',
          description: provider.hasActiveFilters
              ? 'Tidak ada produk yang cocok dengan pencarian atau filter.'
              : 'Belum ada produk yang terdaftar di pasar.',
          actionLabel:
              provider.hasActiveFilters ? 'Reset Filter' : 'Muat Ulang',
          onAction: provider.hasActiveFilters
              ? () {
                  searchController.clear();
                  provider.resetProductFilters();
                }
              : provider.loadProducts,
        ),
      );
    }

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: provider.loadProducts,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: provider.products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final product = provider.products[index];
          return _AdminProductCard(
            product: product,
            isBusy: provider.isProductMutating(product.id),
            onToggleStatus: () => onToggleStatus(product),
            onDelete: () => onDeleteProduct(product),
          );
        },
      ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.isBusy,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final ProductModel product;
  final bool isBusy;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isActive = product.status == 'active';
    final badgeStyle = _productBadgeStyle(product.status);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: product.hasImage
                      ? Image.network(
                          product.imageUrl!.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(),
                        )
                      : _placeholder(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: PreloveColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeStyle.background,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            formatProductStatusLabel(product.status),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: badgeStyle.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: PreloveColors.border, height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onToggleStatus,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isActive
                        ? const Color(0xFFB45309)
                        : PreloveColors.negoText,
                    side: BorderSide(
                      color: isActive
                          ? const Color(0xFFF59E0B)
                          : PreloveColors.negoText,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: isBusy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isActive
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          size: 16,
                        ),
                  label: Text(
                    isActive ? 'Nonaktifkan' : 'Aktifkan',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: PreloveColors.surfaceSubtle,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 26,
        color: PreloveColors.textMuted,
      ),
    );
  }
}

class _AdminFilterChip extends StatelessWidget {
  const _AdminFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: PreloveColors.primaryLight,
      backgroundColor: PreloveColors.background,
      side: BorderSide(
        color: selected ? PreloveColors.primary : PreloveColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? PreloveColors.primary : PreloveColors.textSecondary,
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: PreloveColors.primary),
          const SizedBox(height: 14),
          Text(
            message,
            style: const TextStyle(
              fontSize: 13.5,
              color: PreloveColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminStateMessage extends StatelessWidget {
  const _AdminStateMessage({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: PreloveColors.textMuted),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: PreloveColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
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
        ],
      ),
    );
  }
}

class _BadgeStyle {
  const _BadgeStyle({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

_BadgeStyle _productBadgeStyle(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return const _BadgeStyle(
        background: PreloveColors.negoBg,
        foreground: PreloveColors.negoText,
      );
    case 'sold':
      return const _BadgeStyle(
        background: Color(0xFFE0F2FE),
        foreground: Color(0xFF0369A1),
      );
    case 'inactive':
      return const _BadgeStyle(
        background: Color(0xFFFEF3C7),
        foreground: Color(0xFFB45309),
      );
    default:
      return const _BadgeStyle(
        background: PreloveColors.conditionBg,
        foreground: PreloveColors.textSecondary,
      );
  }
}

_BadgeStyle _orderBadgeStyle(String status) {
  switch (status.toLowerCase()) {
    case 'completed':
      return const _BadgeStyle(
        background: PreloveColors.negoBg,
        foreground: PreloveColors.negoText,
      );
    case 'shipped':
    case 'packed':
      return const _BadgeStyle(
        background: Color(0xFFE0F2FE),
        foreground: Color(0xFF0369A1),
      );
    case 'pending':
      return const _BadgeStyle(
        background: Color(0xFFFEF3C7),
        foreground: Color(0xFFB45309),
      );
    case 'cancelled':
      return const _BadgeStyle(
        background: Color(0xFFFEE2E2),
        foreground: Color(0xFFB91C1C),
      );
    default:
      return const _BadgeStyle(
        background: PreloveColors.conditionBg,
        foreground: PreloveColors.textSecondary,
      );
  }
}
