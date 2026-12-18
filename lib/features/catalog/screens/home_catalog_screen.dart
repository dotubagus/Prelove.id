import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../../../widgets/hero_banner.dart';
import '../../../widgets/prelove_logo.dart';
import '../../transaction/data/notification_repository.dart';
import '../../transaction/providers/cart_provider.dart';
import '../../transaction/screens/notification_center_screen.dart';
import '../models/product_model.dart';
import '../providers/catalog_provider.dart';
import '../widgets/catalog_product_card.dart';
import 'product_detail_screen.dart';
import 'search_filter_screen.dart';
import 'wishlist_screen.dart';

/// Screen 4 (T04): Beranda & Katalog Terbaru.
///
/// Membutuhkan [CatalogProvider] yang sudah didaftarkan pada widget tree
/// menggunakan `ChangeNotifierProvider`.
class HomeCatalogScreen extends StatefulWidget {
  const HomeCatalogScreen({
    super.key,
    this.onSearchTap,
    this.onProductTap,
    this.onWishlistTap,
    this.onCartTap,
    this.onStartSellingTap,
    this.onHowItWorksTap,
    this.autoLoad = true,
  });

  /// Callback saat search bar diketuk (diarahkan ke T05 Pencarian & Filter).
  final VoidCallback? onSearchTap;

  /// Callback saat kartu produk diketuk (diarahkan ke T06 Detail Produk).
  final ValueChanged<ProductModel>? onProductTap;

  /// Callback opsional saat ikon wishlist pada header diketuk.
  final VoidCallback? onWishlistTap;

  /// Callback opsional saat ikon keranjang pada header diketuk.
  final VoidCallback? onCartTap;

  /// Callback opsional untuk tombol "Mulai berjualan" pada banner.
  final VoidCallback? onStartSellingTap;

  /// Callback opsional untuk tombol "Cara kerjanya" pada banner.
  final VoidCallback? onHowItWorksTap;

  /// Jika `true`, otomatis memanggil [CatalogProvider.loadProducts] saat dibuka.
  final bool autoLoad;

  @override
  State<HomeCatalogScreen> createState() => _HomeCatalogScreenState();
}

class _HomeCatalogScreenState extends State<HomeCatalogScreen> {
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<CatalogProvider>();
        provider.loadProducts();
        provider.loadWishlist();
        _loadUnreadNotifications();
      });
    }
  }

  Future<void> _loadUnreadNotifications() async {
    final count = await NotificationRepository().fetchUnreadCount();
    if (!mounted) return;
    setState(() => _unreadNotificationCount = count);
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const NotificationCenterScreen(),
      ),
    );
    if (mounted && widget.autoLoad) {
      _loadUnreadNotifications();
    }
  }

  Future<void> _openSearchFilter({
    String? initialCategoryId,
    bool autoFocusSearch = false,
  }) async {
    final provider = context.read<CatalogProvider>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: SearchFilterScreen(
            initialCategoryId: initialCategoryId,
            onProductTap: widget.onProductTap,
            autoFocusSearch: autoFocusSearch,
          ),
        ),
      ),
    );
    if (mounted && widget.autoLoad) {
      provider.refreshProducts();
    }
  }

  void _openProductDetail(ProductModel product) {
    final provider = context.read<CatalogProvider>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: ProductDetailScreen(product: product),
        ),
      ),
    );
  }

  void _openWishlist() {
    final provider = context.read<CatalogProvider>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: WishlistScreen(onProductTap: widget.onProductTap),
        ),
      ),
    );
  }

  void _showComingSoon(String featureName) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$featureName akan segera tersedia.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PreloveColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Selector<CatalogProvider, int>(
              selector: (_, provider) => provider.wishlistCount,
              builder: (context, wishlistCount, _) {
                CartProvider? cartProvider;
                try {
                  cartProvider = context.watch<CartProvider>();
                } on ProviderNotFoundException {
                  cartProvider = null;
                }
                final cartCount = cartProvider?.items.length ?? 0;

                return _CatalogHeader(
                  wishlistCount: wishlistCount,
                  cartCount: cartCount,
                  unreadNotificationCount: _unreadNotificationCount,
                  onNotificationTap: _openNotifications,
                  onSearchTap: widget.onSearchTap ??
                      () => _openSearchFilter(autoFocusSearch: true),
                  onWishlistTap: widget.onWishlistTap ?? _openWishlist,
                  onCartTap: widget.onCartTap ??
                      () => _showComingSoon('Fitur Keranjang'),
                );
              },
            ),
            const Divider(color: PreloveColors.border, height: 1),
            Expanded(
              child: Consumer<CatalogProvider>(
                builder: (context, provider, _) {
                  final products = provider.products;
                  final activeCategory = provider.selectedCategory;
                  final sectionTitle = activeCategory != null
                      ? 'Kategori: ${activeCategory.label}'
                      : 'Katalog Terbaru';

                  return RefreshIndicator(
                    color: PreloveColors.primary,
                    onRefresh: provider.refreshProducts,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        SliverToBoxAdapter(
                          child: HeroBanner(
                            onStartSellingTap: widget.onStartSellingTap ??
                                () => _showComingSoon('Mulai Berjualan'),
                            onHowItWorksTap: widget.onHowItWorksTap ??
                                () => HowItWorksSheet.show(context),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                        SliverToBoxAdapter(
                          child: _CatalogCategorySection(
                            selectedCategoryId: provider.selectedCategoryId,
                            onCategorySelected: (categoryId) {
                              _openSearchFilter(initialCategoryId: categoryId);
                            },
                            onClearCategory: provider.clearCategory,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    sectionTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                      color: PreloveColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!provider.isLoading && !provider.hasError) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '${products.length} barang',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: PreloveColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 12)),
                        _buildCatalogContent(provider, products),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogContent(
    CatalogProvider provider,
    List<ProductModel> products,
  ) {
    if (provider.isLoading || provider.status == CatalogStatus.initial) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 56, horizontal: 24),
          child: Column(
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Memuat katalog terbaru...',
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

    if (provider.hasError) {
      return SliverToBoxAdapter(
        child: _CatalogStateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat katalog',
          description: provider.errorMessage ??
              'Terjadi kendala saat mengambil data produk. Silakan coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: provider.refreshProducts,
        ),
      );
    }

    if (products.isEmpty) {
      final hasCategoryFilter = provider.selectedCategory != null;
      return SliverToBoxAdapter(
        child: _CatalogStateMessage(
          icon: hasCategoryFilter
              ? Icons.category_outlined
              : Icons.inventory_2_outlined,
          title: hasCategoryFilter
              ? 'Belum ada produk di kategori ini'
              : 'Belum ada produk tersedia',
          description: hasCategoryFilter
              ? 'Coba pilih kategori lain atau tampilkan semua barang terbaru.'
              : 'Katalog masih kosong. Tarik ke bawah atau muat ulang nanti.',
          actionLabel:
              hasCategoryFilter ? 'Lihat Semua Kategori' : 'Muat Ulang',
          onAction: hasCategoryFilter
              ? provider.clearCategory
              : provider.refreshProducts,
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.64,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = products[index];
            return CatalogProductCard(
              product: product,
              negotiatedPrice: provider.acceptedOfferPriceFor(product.id),
              onTap: () {
                if (widget.onProductTap != null) {
                  widget.onProductTap!(product);
                } else {
                  _openProductDetail(product);
                }
              },
            );
          },
          childCount: products.length,
        ),
      ),
    );
  }
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader({
    required this.wishlistCount,
    this.cartCount = 0,
    this.unreadNotificationCount = 0,
    required this.onNotificationTap,
    required this.onSearchTap,
    required this.onWishlistTap,
    required this.onCartTap,
  });

  final int wishlistCount;
  final int cartCount;
  final int unreadNotificationCount;
  final VoidCallback onNotificationTap;
  final VoidCallback onSearchTap;
  final VoidCallback onWishlistTap;
  final VoidCallback onCartTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const PreloveLogo(size: 46, borderRadius: 12),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'prelove.id',
                  style: TextStyle(
                    color: PreloveColors.primary,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              IconButton(
                onPressed: onNotificationTap,
                tooltip: 'Notifikasi',
                visualDensity: VisualDensity.compact,
                icon: Badge(
                  isLabelVisible: unreadNotificationCount > 0,
                  backgroundColor: PreloveColors.primary,
                  label: Text(
                    unreadNotificationCount > 99
                        ? '99+'
                        : '$unreadNotificationCount',
                    style: const TextStyle(fontSize: 10),
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: PreloveColors.textSecondary,
                    size: 22,
                  ),
                ),
              ),
              IconButton(
                onPressed: onWishlistTap,
                tooltip: 'Barang Disukai',
                visualDensity: VisualDensity.compact,
                icon: Badge(
                  isLabelVisible: wishlistCount > 0,
                  backgroundColor: PreloveColors.primary,
                  label: Text(
                    wishlistCount > 99 ? '99+' : '$wishlistCount',
                    style: const TextStyle(fontSize: 10),
                  ),
                  child: const Icon(
                    Icons.favorite_border_rounded,
                    color: PreloveColors.textSecondary,
                    size: 22,
                  ),
                ),
              ),
              IconButton(
                onPressed: onCartTap,
                tooltip: 'Keranjang',
                visualDensity: VisualDensity.compact,
                icon: Badge(
                  isLabelVisible: cartCount > 0,
                  backgroundColor: PreloveColors.primary,
                  label: Text(
                    cartCount > 99 ? '99+' : '$cartCount',
                    style: const TextStyle(fontSize: 10),
                  ),
                  child: const Icon(
                    Icons.shopping_cart_outlined,
                    color: PreloveColors.textSecondary,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: PreloveColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onSearchTap,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: PreloveColors.textMuted,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cari barang preloved impianmu...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: PreloveColors.textMuted,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.tune_rounded,
                      color: PreloveColors.textMuted,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogCategorySection extends StatelessWidget {
  const _CatalogCategorySection({
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.onClearCategory,
  });

  final String? selectedCategoryId;
  final ValueChanged<String?> onCategorySelected;
  final VoidCallback onClearCategory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Telusuri Kategori',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: PreloveColors.textPrimary,
                  ),
                ),
              ),
              if (selectedCategoryId != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onClearCategory,
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: PreloveColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: catalogCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final category = catalogCategories[index];
              final isSelected = selectedCategoryId == category.id;

              return GestureDetector(
                onTap: () => onCategorySelected(category.id),
                child: SizedBox(
                  width: 72,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? PreloveColors.primaryLight
                              : PreloveColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? PreloveColors.primary
                                : PreloveColors.border.withValues(alpha: 0.6),
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Icon(
                          category.icon,
                          size: 24,
                          color: isSelected
                              ? PreloveColors.primary
                              : PreloveColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        category.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.15,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? PreloveColors.primary
                              : PreloveColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CatalogStateMessage extends StatelessWidget {
  const _CatalogStateMessage({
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      child: Column(
        children: [
          Icon(
            icon,
            size: 46,
            color: PreloveColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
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
