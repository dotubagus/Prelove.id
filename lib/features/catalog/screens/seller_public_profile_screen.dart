import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../providers/catalog_provider.dart';
import '../repositories/review_repository.dart';
import '../widgets/catalog_product_card.dart';
import 'product_detail_screen.dart';

/// Halaman Profil Toko Publik: menampilkan info toko, rating/ulasan, dan
/// katalog produk aktif milik penjual tertentu.
class SellerPublicProfileScreen extends StatefulWidget {
  const SellerPublicProfileScreen({
    super.key,
    required this.sellerId,
    this.initialSellerName,
    this.onProductTap,
    this.repository,
  });

  final String sellerId;
  final String? initialSellerName;
  final ValueChanged<ProductModel>? onProductTap;
  final ReviewRepository? repository;

  @override
  State<SellerPublicProfileScreen> createState() =>
      _SellerPublicProfileScreenState();
}

class _SellerPublicProfileScreenState extends State<SellerPublicProfileScreen> {
  late final ReviewRepository _repository;
  bool _isLoading = true;
  String? _errorMessage;
  SellerStoreProfile? _store;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ReviewRepository();
    _loadStoreProfile();
  }

  Future<void> _loadStoreProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile =
          await _repository.fetchSellerPublicProfile(widget.sellerId);
      if (!mounted) return;
      setState(() {
        _store = profile;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat profil toko penjual.';
        _isLoading = false;
      });
    }
  }

  void _openProduct(ProductModel product) {
    if (widget.onProductTap != null) {
      widget.onProductTap!(product);
      return;
    }
    CatalogProvider? catalogProvider;
    try {
      catalogProvider = context.read<CatalogProvider>();
    } on ProviderNotFoundException {
      catalogProvider = null;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => catalogProvider != null
            ? ChangeNotifierProvider<CatalogProvider>.value(
                value: catalogProvider,
                child: ProductDetailScreen(product: product),
              )
            : ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = _store?.storeName ??
        (widget.initialSellerName?.isNotEmpty == true
            ? widget.initialSellerName!
            : 'Profil Toko');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: PreloveColors.surfaceSubtle,
        appBar: AppBar(
          backgroundColor: PreloveColors.background,
          foregroundColor: PreloveColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            titleText,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: PreloveColors.textPrimary,
            ),
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: PreloveColors.border),
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: PreloveColors.primary),
              )
            : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadStoreProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PreloveColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _buildLoadedBody(_store!),
      ),
    );
  }

  Widget _buildLoadedBody(SellerStoreProfile store) {
    CatalogProvider? catalogProvider;
    try {
      catalogProvider = context.watch<CatalogProvider>();
    } on ProviderNotFoundException {
      catalogProvider = null;
    }

    return Column(
      children: [
        Container(
          color: PreloveColors.background,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: PreloveColors.primaryLight,
                backgroundImage: (store.avatarUrl != null &&
                        store.avatarUrl!.isNotEmpty)
                    ? NetworkImage(store.avatarUrl!)
                    : null,
                child: (store.avatarUrl == null || store.avatarUrl!.isEmpty)
                    ? const Icon(
                        Icons.storefront_rounded,
                        color: PreloveColors.primary,
                        size: 28,
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            store.storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: PreloveColors.textPrimary,
                            ),
                          ),
                        ),
                        if (store.isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 17,
                            color: Color(0xFF2563EB),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Pemilik: ${store.ownerName}'
                      '${store.city != null && store.city!.isNotEmpty ? ' • ${store.city}' : ''}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          store.reviews.isEmpty
                              ? 'Belum ada ulasan'
                              : '${store.averageRating.toStringAsFixed(1)} (${store.reviews.length} ulasan)',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${store.products.length} produk aktif',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          color: PreloveColors.background,
          child: TabBar(
            labelColor: PreloveColors.primary,
            unselectedLabelColor: PreloveColors.textSecondary,
            indicatorColor: PreloveColors.primary,
            tabs: [
              Tab(text: 'Produk (${store.products.length})'),
              Tab(text: 'Ulasan (${store.reviews.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            children: [
              store.products.isEmpty
                  ? const Center(
                      child: Text(
                        'Toko ini belum memiliki produk aktif.',
                        style: TextStyle(color: PreloveColors.textSecondary),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.64,
                      ),
                      itemCount: store.products.length,
                      itemBuilder: (context, index) {
                        final product = store.products[index];
                        return CatalogProductCard(
                          product: product,
                          negotiatedPrice:
                              catalogProvider?.acceptedOfferPriceFor(product.id),
                          onTap: () => _openProduct(product),
                        );
                      },
                    ),
              store.reviews.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada ulasan dari pembeli.',
                        style: TextStyle(color: PreloveColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: store.reviews.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final review = store.reviews[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: PreloveColors.surfaceCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: PreloveColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      review.displayBuyerName,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: PreloveColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(
                                      5,
                                      (i) => Icon(
                                        i < review.rating
                                            ? Icons.star_rounded
                                            : Icons.star_border_rounded,
                                        size: 16,
                                        color: const Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (review.productTitle != null &&
                                  review.productTitle!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  review.productTitle!,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: PreloveColors.textMuted,
                                  ),
                                ),
                              ],
                              if (review.comment != null &&
                                  review.comment!.trim().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  review.comment!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: PreloveColors.textPrimary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ],
    );
  }
}
