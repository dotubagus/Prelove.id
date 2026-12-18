import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../../auth_profile/providers/auth_provider.dart';
import '../../transaction/models/chat_models.dart' hide formatRupiah;
import '../../transaction/providers/cart_provider.dart';
import '../../transaction/providers/chat_provider.dart';
import '../../transaction/screens/chat_nego_screen.dart';
import '../models/product_model.dart';
import '../providers/catalog_provider.dart';
import '../repositories/review_repository.dart';
import 'seller_public_profile_screen.dart';
import '../repositories/catalog_repository.dart';

/// Screen 6 (T06): Detail Produk & Wishlist Offline SQLite.
///
/// Membutuhkan [CatalogProvider] yang sudah disediakan pada widget tree.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    this.product,
    this.productId,
    this.onChatNegoTap,
    this.onAddToCartTap,
  }) : assert(
          product != null || productId != null,
          'Salah satu dari product atau productId harus diisi.',
        );

  /// Data produk awal (jika tersedia, langsung ditampilkan tanpa menunggu jaringan).
  final ProductModel? product;

  /// ID produk untuk memuat detail langsung dari Supabase jika [product] null.
  final String? productId;

  /// Callback opsional untuk tombol Chat Nego (integrasi T07).
  final ValueChanged<ProductModel>? onChatNegoTap;

  /// Callback opsional untuk tombol Tambah ke Keranjang (integrasi T08).
  final ValueChanged<ProductModel>? onAddToCartTap;

  String get resolvedProductId => product?.id ?? productId!;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  bool _isTogglingWishlist = false;
  int? _acceptedOfferPrice;
  double _sellerRating = 0;
  int _sellerReviewCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogProvider>().loadProductDetail(
            productId: widget.resolvedProductId,
            initialProduct: widget.product,
          );
      _loadAcceptedOfferPrice();
      _loadSellerRating();
    });
  }

  Future<void> _loadSellerRating() async {
    final sellerId = widget.product?.sellerId ?? '';
    if (sellerId.isEmpty) return;
    final summary = await ReviewRepository().fetchSellerRatingSummary(sellerId);
    if (!mounted) return;
    setState(() {
      _sellerRating = summary.average;
      _sellerReviewCount = summary.count;
    });
  }

  Future<void> _loadAcceptedOfferPrice() async {
    ChatProvider? chatProvider;
    try {
      chatProvider = Provider.of<ChatProvider>(context, listen: false);
    } on ProviderNotFoundException {
      chatProvider = null;
    }
    if (chatProvider == null) return;
    final price = await chatProvider.fetchAcceptedOfferPriceForProduct(
      widget.resolvedProductId,
    );
    if (!mounted) return;
    setState(() => _acceptedOfferPrice = price);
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

  Future<void> _handleToggleWishlist(ProductModel product) async {
    if (_isTogglingWishlist) return;
    setState(() => _isTogglingWishlist = true);
    try {
      final isNowSaved =
          await context.read<CatalogProvider>().toggleWishlist(product);
      _showSnackBar(
        isNowSaved
            ? 'Ditambahkan ke Barang Disukai.'
            : 'Dihapus dari Barang Disukai.',
      );
    } on CatalogRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal memperbarui wishlist.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isTogglingWishlist = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CatalogProvider>(
      builder: (context, provider, _) {
        final product = provider.selectedProduct?.id == widget.resolvedProductId
            ? provider.selectedProduct
            : widget.product;
        final isSaved =
            product != null && provider.isWishlisted(product.id);

        return Scaffold(
          backgroundColor: PreloveColors.background,
          appBar: AppBar(
            backgroundColor: PreloveColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            foregroundColor: PreloveColors.textPrimary,
            title: const Text(
              'Detail Produk',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: PreloveColors.textPrimary,
              ),
            ),
            actions: [
              if (product != null)
                IconButton(
                  tooltip: isSaved
                      ? 'Hapus dari Barang Disukai'
                      : 'Simpan ke Barang Disukai',
                  onPressed: _isTogglingWishlist
                      ? null
                      : () => _handleToggleWishlist(product),
                  icon: Icon(
                    isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isSaved
                        ? PreloveColors.primary
                        : PreloveColors.textSecondary,
                  ),
                ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(color: PreloveColors.border, height: 1),
            ),
          ),
          body: _buildBody(provider, product),
          bottomNavigationBar: product != null &&
                  !provider.isDetailLoading &&
                  !provider.hasDetailError
              ? _buildBottomActions(product)
              : null,
        );
      },
    );
  }

  Widget _buildBody(CatalogProvider provider, ProductModel? product) {
    if (provider.isDetailLoading && product == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Memuat detail produk...',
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

    if (provider.hasDetailError && product == null) {
      return Center(
        child: _DetailStateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat detail produk',
          description: provider.detailErrorMessage ??
              'Terjadi kendala saat mengambil informasi produk.',
          actionLabel: 'Coba Lagi',
          onAction: () =>
              provider.refreshProductDetail(widget.resolvedProductId),
        ),
      );
    }

    if (product == null) {
      return Center(
        child: _DetailStateMessage(
          icon: Icons.inventory_2_outlined,
          title: 'Produk tidak ditemukan',
          description:
              'Produk yang kamu cari mungkin sudah dihapus atau tidak tersedia.',
          actionLabel: 'Kembali',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final description = product.description?.trim() ?? '';

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => provider.refreshProductDetail(product.id),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: _buildProductImage(product),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _acceptedOfferPrice != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatRupiah(_acceptedOfferPrice!),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: PreloveColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    product.formattedPrice,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: PreloveColors.textMuted,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                product.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: PreloveColors.primary,
                                ),
                              ),
                      ),
                      if (_acceptedOfferPrice != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PreloveColors.negoBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Harga Nego Disetujui',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PreloveColors.negoText,
                            ),
                          ),
                        ),
                      ] else if (product.isNegotiable) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PreloveColors.negoBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Bisa Nego',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PreloveColors.negoText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    product.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: PreloveColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: PreloveColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: PreloveColors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _SpecItem(
                                icon: Icons.verified_outlined,
                                label: 'Kondisi',
                                value: product.condition,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SpecItem(
                                icon: Icons.category_outlined,
                                label: 'Kategori',
                                value: product.category,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(
                            color: PreloveColors.border,
                            height: 1,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _SpecItem(
                                icon: Icons.location_on_outlined,
                                label: 'Kota',
                                value: product.city,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SpecItem(
                                icon: Icons.inventory_2_outlined,
                                label: 'Stok',
                                value: product.stock > 0
                                    ? '${product.stock} tersedia'
                                    : 'Stok habis',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (product.sellerId.isNotEmpty) ...[
                    InkWell(
                      onTap: () {
                        final catalogProvider = context.read<CatalogProvider>();
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ChangeNotifierProvider<CatalogProvider>.value(
                              value: catalogProvider,
                              child: SellerPublicProfileScreen(
                                sellerId: product.sellerId,
                              ),
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: PreloveColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: PreloveColors.border),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 20,
                              backgroundColor: PreloveColors.primaryLight,
                              child: Icon(
                                Icons.storefront_rounded,
                                color: PreloveColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Profil Toko Penjual',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: PreloveColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: Color(0xFFF59E0B),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        _sellerReviewCount > 0
                                            ? '${_sellerRating.toStringAsFixed(1)} ($_sellerReviewCount ulasan) • ${product.city}'
                                            : 'Lihat etalase & ulasan • ${product.city}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: PreloveColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Text(
                              'Kunjungi',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: PreloveColors.primary,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: PreloveColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'Deskripsi Produk',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description.isNotEmpty
                        ? description
                        : 'Belum ada deskripsi produk.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: description.isNotEmpty
                          ? PreloveColors.textSecondary
                          : PreloveColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(ProductModel product) {
    if (!product.hasImage) {
      return _buildImagePlaceholder(Icons.image_outlined);
    }

    return Image.network(
      product.imageUrl!.trim(),
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: PreloveColors.surfaceSubtle,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(color: PreloveColors.primary),
        );
      },
      errorBuilder: (_, _, _) =>
          _buildImagePlaceholder(Icons.broken_image_outlined),
    );
  }

  Widget _buildImagePlaceholder(IconData icon) {
    return Container(
      color: PreloveColors.surfaceSubtle,
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: 56,
        color: PreloveColors.textMuted,
      ),
    );
  }

  bool _isOwnProduct(BuildContext context, ProductModel product) {
    if (product.sellerId.isEmpty) return false;
    try {
      final currentUserId =
          Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
      return currentUserId != null && currentUserId == product.sellerId;
    } on ProviderNotFoundException {
      return false;
    }
  }

  Future<void> _openFallbackChatNego(ProductModel product) async {
    if (product.sellerId.isEmpty) {
      _showSnackBar('Informasi penjual tidak tersedia untuk produk ini.');
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatNegoScreen(
          productId: product.id,
          counterpartId: product.sellerId,
          initialProduct: ChatProductSummary(
            id: product.id,
            sellerId: product.sellerId,
            title: product.title,
            price: product.price,
            condition: product.condition,
            city: product.city,
            isNegotiable: product.isNegotiable,
            imageUrl: product.imageUrl,
            status: product.status,
          ),
        ),
      ),
    );
    if (!mounted) return;
    _loadAcceptedOfferPrice();
  }

  Future<void> _handleFallbackAddToCart(ProductModel product) async {
    CartProvider? cartProvider;
    try {
      cartProvider = Provider.of<CartProvider>(context, listen: false);
    } on ProviderNotFoundException {
      cartProvider = null;
    }
    if (cartProvider == null) {
      _showSnackBar('Fitur Tambah ke Keranjang akan segera tersedia.');
      return;
    }
    final added = await cartProvider.addProductToCart(
      productId: product.id,
      agreedPrice: _acceptedOfferPrice,
    );
    if (!mounted) return;
    if (added) {
      _showSnackBar('"${product.title}" ditambahkan ke keranjang.');
    } else {
      _showSnackBar(
        cartProvider.actionErrorMessage ??
            'Gagal menambahkan barang ke keranjang.',
        isError: true,
      );
    }
  }

  Widget _buildBottomActions(ProductModel product) {
    if (_isOwnProduct(context, product)) {
      return Container(
        decoration: const BoxDecoration(
          color: PreloveColors.surfaceSubtle,
          border: Border(top: BorderSide(color: PreloveColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: const SafeArea(
          top: false,
          child: Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 20,
                color: PreloveColors.primary,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ini produk yang Anda jual. Anda tidak dapat menego atau memasukkannya ke keranjang.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: PreloveColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isOutOfStock = product.stock <= 0 || !product.isActive;
    CartProvider? cartProvider;
    try {
      cartProvider = Provider.of<CartProvider>(context, listen: true);
    } on ProviderNotFoundException {
      cartProvider = null;
    }
    final isInCart =
        cartProvider?.items.any((item) => item.productId == product.id) ??
            false;
    final isDisabled = isOutOfStock || isInCart;

    return Container(
      decoration: const BoxDecoration(
        color: PreloveColors.background,
        border: Border(top: BorderSide(color: PreloveColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  if (widget.onChatNegoTap != null) {
                    widget.onChatNegoTap!(product);
                  } else {
                    _openFallbackChatNego(product);
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: PreloveColors.primary,
                  side: const BorderSide(color: PreloveColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: const Text(
                  'Chat Nego',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: isDisabled
                    ? null
                    : () {
                        if (widget.onAddToCartTap != null) {
                          widget.onAddToCartTap!(product);
                        } else {
                          _handleFallbackAddToCart(product);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: PreloveColors.border,
                  disabledForegroundColor: PreloveColors.textMuted,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  isInCart
                      ? Icons.check_circle_outline_rounded
                      : Icons.add_shopping_cart_rounded,
                  size: 18,
                ),
                label: Text(
                  isOutOfStock
                      ? 'Stok Habis'
                      : (isInCart
                          ? 'Telah Ditambahkan'
                          : 'Tambah ke Keranjang'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecItem extends StatelessWidget {
  const _SpecItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: PreloveColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: PreloveColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value.isNotEmpty ? value : '-',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: PreloveColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailStateMessage extends StatelessWidget {
  const _DetailStateMessage({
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
