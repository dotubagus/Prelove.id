import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';

/// Compact product summary card pinned above the chat message stream.
class ProductSummaryCard extends StatelessWidget {
  const ProductSummaryCard({
    super.key,
    required this.product,
    this.acceptedOffer,
    this.onTapOffer,
    this.onAddToCart,
    this.isInCart = false,
    this.isAddingToCart = false,
    this.isBusy = false,
  });

  final ChatProductSummary product;
  final ChatMessage? acceptedOffer;
  final VoidCallback? onTapOffer;
  final VoidCallback? onAddToCart;
  final bool isInCart;
  final bool isAddingToCart;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final hasAgreedPrice = acceptedOffer?.offerPrice != null;
    final isSold = product.isSold;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: PreloveColors.surfaceCard,
        border: Border(
          bottom: BorderSide(color: PreloveColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductThumbnail(imageUrl: product.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PreloveColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatRupiah(product.price),
                          style: TextStyle(
                            color: hasAgreedPrice
                                ? PreloveColors.textMuted
                                : PreloveColors.primary,
                            fontSize: hasAgreedPrice ? 12 : 15,
                            fontWeight: FontWeight.w800,
                            decoration: hasAgreedPrice
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                        if (hasAgreedPrice)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: PreloveColors.negoBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Deal ${formatRupiah(acceptedOffer!.offerPrice!)}',
                              style: const TextStyle(
                                color: PreloveColors.negoText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _InfoChip(
                          label: product.condition,
                          backgroundColor: PreloveColors.conditionBg,
                          textColor: PreloveColors.textSecondary,
                        ),
                        _InfoChip(
                          label: product.isNegotiable
                              ? 'Bisa Nego'
                              : 'Harga Pas',
                          backgroundColor: product.isNegotiable
                              ? PreloveColors.negoBg
                              : PreloveColors.surfaceSubtle,
                          textColor: product.isNegotiable
                              ? PreloveColors.negoText
                              : PreloveColors.textMuted,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: PreloveColors.textMuted,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              product.city.toUpperCase(),
                              style: const TextStyle(
                                color: PreloveColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isSold) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: ElevatedButton.icon(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: PreloveColors.border,
                  disabledForegroundColor: PreloveColors.textMuted,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.block_rounded, size: 16),
                label: const Text(
                  'Produk Terjual',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else if ((product.isNegotiable && onTapOffer != null) ||
              (hasAgreedPrice && onAddToCart != null)) ...[
            const SizedBox(height: 10),
            if (hasAgreedPrice && onAddToCart != null)
              Row(
                children: [
                  if (product.isNegotiable && onTapOffer != null) ...[
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: OutlinedButton.icon(
                          onPressed: isBusy ? null : onTapOffer,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: PreloveColors.primary,
                            side: const BorderSide(color: PreloveColors.primary),
                            backgroundColor: PreloveColors.primaryLight,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.local_offer_outlined, size: 15),
                          label: const Text(
                            'Nego Ulang',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 38,
                      child: ElevatedButton.icon(
                        onPressed: (isBusy || isAddingToCart || isInCart)
                            ? null
                            : onAddToCart,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PreloveColors.negoText,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: PreloveColors.border,
                          disabledForegroundColor: PreloveColors.textMuted,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: Icon(
                          isInCart
                              ? Icons.check_circle_outline_rounded
                              : Icons.add_shopping_cart_rounded,
                          size: 16,
                        ),
                        label: Text(
                          isInCart
                              ? 'Telah Ditambahkan'
                              : (isAddingToCart
                                  ? 'Menambahkan...'
                                  : 'Tambahkan ke Keranjang'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                height: 36,
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onTapOffer,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PreloveColors.primary,
                    side: const BorderSide(color: PreloveColors.primary),
                    backgroundColor: PreloveColors.primaryLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.local_offer_outlined, size: 16),
                  label: Text(
                    hasAgreedPrice
                        ? 'Ajukan Tawaran Baru'
                        : 'Ajukan Tawaran Nego',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    Widget child;
    if (url == null || url.isEmpty) {
      child = const _PlaceholderIcon();
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      child = Image.network(
        url,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PlaceholderIcon(),
      );
    } else if (url.startsWith('assets/')) {
      child = Image.asset(
        url,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PlaceholderIcon(),
      );
    } else {
      child = const _PlaceholderIcon();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 68,
        height: 68,
        color: PreloveColors.surfaceSubtle,
        child: child,
      ),
    );
  }
}

class _PlaceholderIcon extends StatelessWidget {
  const _PlaceholderIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.shopping_bag_outlined,
        color: PreloveColors.textMuted,
        size: 28,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
