import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/cart_models.dart';
import '../models/chat_models.dart';

/// Sticky bottom breakdown displaying subtotal, service fee, PPN 11%,
/// total price, and Checkout CTA for selected cart items.
class CartSummaryPanel extends StatelessWidget {
  const CartSummaryPanel({
    super.key,
    required this.summary,
    required this.isBusy,
    required this.onCheckout,
  });

  final CartPriceSummary summary;
  final bool isBusy;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final serviceFeePercent = (summary.serviceFeeRate * 100).round();
    final taxPercent = (summary.taxRate * 100).round();
    final hasSelection = summary.selectedItemCount > 0;

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: PreloveColors.surfaceCard,
          border: const Border(
            top: BorderSide(color: PreloveColors.border),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PriceRow(
              label: hasSelection
                  ? 'Subtotal (${summary.selectedTotalQuantity} barang)'
                  : 'Subtotal',
              value: formatRupiah(summary.subtotal),
            ),
            const SizedBox(height: 6),
            _PriceRow(
              label: 'Biaya Layanan ($serviceFeePercent%)',
              value: formatRupiah(summary.serviceFee),
            ),
            const SizedBox(height: 6),
            _PriceRow(
              label: 'PPN ($taxPercent%)',
              value: formatRupiah(summary.taxAmount),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: PreloveColors.border),
            ),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Harga',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: PreloveColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  formatRupiah(summary.totalAmount),
                  style: const TextStyle(
                    color: PreloveColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: (!hasSelection || isBusy) ? null : onCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  disabledBackgroundColor:
                      PreloveColors.primary.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  hasSelection
                      ? 'Checkout (${summary.selectedItemCount})'
                      : 'Pilih Barang untuk Checkout',
                  style: const TextStyle(
                    fontSize: 15,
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

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PreloveColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: PreloveColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
