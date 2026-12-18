import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/seller_order.dart';

/// Kartu pesanan masuk untuk Screen 12: Pesanan Masuk & Input Resi.
class SellerOrderCard extends StatelessWidget {
  const SellerOrderCard({
    super.key,
    required this.order,
    required this.isProcessing,
    this.onPackTap,
    this.onTrackingTap,
    this.onCancelTap,
  });

  final SellerOrder order;
  final bool isProcessing;
  final VoidCallback? onPackTap;
  final VoidCallback? onTrackingTap;
  final VoidCallback? onCancelTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.invoiceCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.formattedDate,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: PreloveColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _OrderStatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: PreloveColors.border, height: 1),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OrderProductThumbnail(imageUrl: order.productImageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.displayProductTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: PreloveColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _InfoLine(
                      icon: Icons.person_outline_rounded,
                      text: 'Pembeli: ${order.displayBuyerName}',
                    ),
                    const SizedBox(height: 3),
                    _InfoLine(
                      icon: Icons.local_shipping_outlined,
                      text: 'Kurir: ${order.displayCourier}',
                    ),
                    const SizedBox(height: 3),
                    _InfoLine(
                      icon: Icons.location_on_outlined,
                      text: order.shippingAddress,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (order.hasTrackingNumber) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: PreloveColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: PreloveColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    size: 16,
                    color: PreloveColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'No. Resi: ${order.trackingNumber}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: PreloveColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(color: PreloveColors.border, height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Pesanan',
                      style: TextStyle(
                        fontSize: 11,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                    Text(
                      order.formattedTotal,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isProcessing)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: PreloveColors.primary,
                    ),
                  ),
                ),
              _buildActionButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    switch (order.status) {
      case SellerOrderStatus.pending:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onCancelTap != null) ...[
              OutlinedButton(
                onPressed: isProcessing ? null : onCancelTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Batalkan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
            ],
            ElevatedButton.icon(
              onPressed: isProcessing ? null : onPackTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: PreloveColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.inventory_2_outlined, size: 17),
              label: const Text(
                'Kemas Pesanan',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      case SellerOrderStatus.packed:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onCancelTap != null) ...[
              OutlinedButton(
                onPressed: isProcessing ? null : onCancelTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Batalkan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
            ],
            ElevatedButton.icon(
              onPressed: isProcessing ? null : onTrackingTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: PreloveColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.local_shipping_outlined, size: 17),
              label: const Text(
                'Input Resi & Kirim',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      case SellerOrderStatus.shipped:
        return OutlinedButton.icon(
          onPressed: isProcessing ? null : onTrackingTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: PreloveColors.primary,
            side: const BorderSide(color: PreloveColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text(
            'Ubah Resi',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        );
      case SellerOrderStatus.completed:
      case SellerOrderStatus.cancelled:
        return const SizedBox.shrink();
    }
  }
}

class _OrderProductThumbnail extends StatelessWidget {
  const _OrderProductThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 72,
        height: 72,
        color: PreloveColors.surfaceSubtle,
        child: url != null && url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const _PlaceholderIcon(),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: PreloveColors.primary,
                      ),
                    ),
                  );
                },
              )
            : const _PlaceholderIcon(),
      ),
    );
  }
}

class _PlaceholderIcon extends StatelessWidget {
  const _PlaceholderIcon();

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.shopping_bag_outlined,
      size: 26,
      color: PreloveColors.textMuted,
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.text,
    this.maxLines = 1,
  });

  final IconData icon;
  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 13.5, color: PreloveColors.textMuted),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.3,
              color: PreloveColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.status});

  final SellerOrderStatus status;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;

    switch (status) {
      case SellerOrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
      case SellerOrderStatus.packed:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
      case SellerOrderStatus.shipped:
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF6D28D9);
      case SellerOrderStatus.completed:
        bg = PreloveColors.negoBg;
        fg = PreloveColors.negoText;
      case SellerOrderStatus.cancelled:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
