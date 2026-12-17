import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/product_model.dart';
import '../providers/catalog_provider.dart';
import '../repositories/catalog_repository.dart';
import 'product_detail_screen.dart';

/// Screen Barang Disukai (Wishlist Offline SQLite) — bagian dari T06.
///
/// Membaca daftar item dari tabel lokal `wishlist_items` melalui [CatalogProvider]
/// sehingga tetap dapat dibuka saat perangkat sedang offline.
class WishlistScreen extends StatefulWidget {
  const WishlistScreen({
    super.key,
    this.onProductTap,
  });

  /// Callback opsional saat item wishlist diketuk.
  final ValueChanged<ProductModel>? onProductTap;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogProvider>().loadWishlist(forceRefresh: true);
    });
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

  Future<void> _handleRemoveItem(WishlistItemModel item) async {
    try {
      await context.read<CatalogProvider>().removeWishlistItem(item.productId);
      _showSnackBar('${item.title} dihapus dari Barang Disukai.');
    } on CatalogRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal menghapus barang dari wishlist.', isError: true);
    }
  }

  void _openItemDetail(WishlistItemModel item) {
    final fallbackProduct = item.toFallbackProduct();
    if (widget.onProductTap != null) {
      widget.onProductTap!(fallbackProduct);
      return;
    }

    final provider = context.read<CatalogProvider>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: ProductDetailScreen(
            product: fallbackProduct,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PreloveColors.background,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: PreloveColors.textPrimary,
        title: const Text(
          'Barang Disukai',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: Consumer<CatalogProvider>(
        builder: (context, provider, _) {
          if (provider.isWishlistLoading ||
              provider.wishlistStatus == CatalogStatus.initial) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: PreloveColors.primary),
                    SizedBox(height: 14),
                    Text(
                      'Memuat barang disukai...',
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

          if (provider.hasWishlistError) {
            return Center(
              child: _WishlistStateMessage(
                icon: Icons.error_outline_rounded,
                title: 'Gagal memuat barang disukai',
                description: provider.wishlistErrorMessage ??
                    'Terjadi kendala saat membaca penyimpanan lokal.',
                actionLabel: 'Coba Lagi',
                onAction: () => provider.loadWishlist(forceRefresh: true),
              ),
            );
          }

          final items = provider.wishlistItems;
          if (items.isEmpty) {
            return Center(
              child: _WishlistStateMessage(
                icon: Icons.favorite_border_rounded,
                title: 'Belum ada barang disukai',
                description:
                    'Simpan barang preloved favoritmu agar mudah ditemukan '
                    'kembali, bahkan saat sedang offline.',
                actionLabel: 'Jelajahi Katalog',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            );
          }

          return Column(
            children: [
              Container(
                width: double.infinity,
                color: PreloveColors.surfaceSubtle,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.offline_pin_outlined,
                      size: 16,
                      color: PreloveColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${items.length} barang tersimpan offline di perangkat',
                        style: const TextStyle(
                          fontSize: 12,
                          color: PreloveColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: PreloveColors.primary,
                  onRefresh: () => provider.loadWishlist(forceRefresh: true),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _WishlistItemCard(
                        item: item,
                        onTap: () => _openItemDetail(item),
                        onRemove: () => _handleRemoveItem(item),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WishlistItemCard extends StatelessWidget {
  const _WishlistItemCard({
    required this.item,
    required this.onTap,
    required this.onRemove,
  });

  final WishlistItemModel item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PreloveColors.surfaceCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PreloveColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: _buildThumbnail(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: PreloveColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.formattedPrice,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: PreloveColors.conditionBg,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            item.condition,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: PreloveColors.textMuted,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            item.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: PreloveColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus wishlist',
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: PreloveColors.textSecondary,
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if (!item.hasImage) {
      return _buildPlaceholder(Icons.image_outlined);
    }

    return Image.network(
      item.imageUrl!.trim(),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _buildPlaceholder(Icons.broken_image_outlined),
    );
  }

  Widget _buildPlaceholder(IconData icon) {
    return Container(
      color: PreloveColors.surfaceSubtle,
      alignment: Alignment.center,
      child: Icon(icon, size: 28, color: PreloveColors.textMuted),
    );
  }
}

class _WishlistStateMessage extends StatelessWidget {
  const _WishlistStateMessage({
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
