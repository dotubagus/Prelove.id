import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/cart_models.dart';
import '../models/chat_models.dart';

/// Card displaying a single shopping cart item with selection checkbox,
/// quantity stepper, negotiated price badge, and remove button.
class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isBusy,
    required this.onToggleSelected,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final bool isSelected;
  final bool isBusy;
  final ValueChanged<bool?> onToggleSelected;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final available = item.isAvailable;
    final showDiscountedNego =
        item.hasAgreedPrice && item.agreedPrice! < product.price;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(6, 12, 12, 12),
      decoration: BoxDecoration(
        color: available ? PreloveColors.surfaceCard : PreloveColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected && available
              ? PreloveColors.primary.withValues(alpha: 0.45)
              : PreloveColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: available && isSelected,
                onChanged: (!available || isBusy) ? null : onToggleSelected,
                activeColor: PreloveColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              _CartThumbnail(
                imageUrl: product.imageUrl,
                isAvailable: available,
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
                            style: TextStyle(
                              color: available
                                  ? PreloveColors.textPrimary
                                  : PreloveColors.textMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isBusy ? null : onRemove,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: PreloveColors.textMuted,
                          ),
                          tooltip: 'Hapus dari keranjang',
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MiniBadge(
                          label: product.condition,
                          backgroundColor: PreloveColors.conditionBg,
                          textColor: PreloveColors.textSecondary,
                        ),
                        if (item.hasAgreedPrice)
                          const _MiniBadge(
                            label: 'Harga Nego',
                            backgroundColor: PreloveColors.negoBg,
                            textColor: PreloveColors.negoText,
                          ),
                        if (!available)
                          _MiniBadge(
                            label: product.status == 'sold'
                                ? 'Terjual'
                                : 'Stok Habis',
                            backgroundColor: const Color(0xFFFEE2E2),
                            textColor: const Color(0xFFB91C1C),
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 12,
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
                    if (product.sellerName != null &&
                        product.sellerName!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Penjual: ${product.sellerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PreloveColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatRupiah(item.effectiveUnitPrice),
                          style: TextStyle(
                            color: available
                                ? PreloveColors.primary
                                : PreloveColors.textMuted,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (showDiscountedNego)
                          Text(
                            formatRupiah(product.price),
                            style: const TextStyle(
                              color: PreloveColors.textMuted,
                              fontSize: 12,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: PreloveColors.border),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Text(
                  'Subtotal item: ',
                  style: const TextStyle(
                    color: PreloveColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Expanded(
                  child: Text(
                    formatRupiah(item.lineTotal),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: PreloveColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isBusy)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: PreloveColors.primary,
                      ),
                    ),
                  )
                else
                  _QuantityStepper(
                    quantity: item.quantity,
                    canDecrement: available && item.quantity > 1,
                    canIncrement: available && item.quantity < item.maxQuantity,
                    onDecrement: onDecrement,
                    onIncrement: onIncrement,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartThumbnail extends StatelessWidget {
  const _CartThumbnail({
    required this.imageUrl,
    required this.isAvailable,
  });

  final String? imageUrl;
  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    Widget imageWidget;
    if (url == null || url.isEmpty) {
      imageWidget = const _PlaceholderThumb();
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      imageWidget = Image.network(
        url,
        width: 74,
        height: 74,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PlaceholderThumb(),
      );
    } else if (url.startsWith('assets/')) {
      imageWidget = Image.asset(
        url,
        width: 74,
        height: 74,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PlaceholderThumb(),
      );
    } else {
      imageWidget = const _PlaceholderThumb();
    }

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 74,
          height: 74,
          color: PreloveColors.surfaceSubtle,
          child: imageWidget,
        ),
      ),
    );
  }
}

class _PlaceholderThumb extends StatelessWidget {
  const _PlaceholderThumb();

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

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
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
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final bool canDecrement;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: 'Kurangi jumlah',
            onPressed: canDecrement ? onDecrement : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PreloveColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'Tambah jumlah',
            onPressed: canIncrement ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(
          icon,
          size: 16,
          color: onPressed != null
              ? PreloveColors.textPrimary
              : PreloveColors.textMuted,
        ),
      ),
    );
  }
}
