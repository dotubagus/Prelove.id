import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/cart_models.dart';
import '../models/chat_models.dart';
import '../providers/checkout_order_provider.dart';

/// Checkout tab content: shipping address picker, product summary,
/// JNE / J&T / SiCepat courier selector, payment selector, cost breakdown, and Submit Order CTA.
class CheckoutTabView extends StatelessWidget {
  const CheckoutTabView({
    super.key,
    required this.provider,
    required this.onSubmitOrder,
    this.userWalletBalance = 0,
    this.onOpenWalletTopUp,
    this.onOpenOrdersTab,
  });

  final CheckoutOrderProvider provider;
  final VoidCallback onSubmitOrder;
  final int userWalletBalance;
  final VoidCallback? onOpenWalletTopUp;
  final VoidCallback? onOpenOrdersTab;

  Future<void> _openAddAddressSheet(BuildContext context) async {
    final result = await _AddAddressBottomSheet.show(context);
    if (result == null) return;
    provider.addCustomAddress(
      label: result.label,
      recipientName: result.recipientName,
      phone: result.phone,
      address: result.address,
      city: result.city,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Loading State
    if (provider.isLoadingCheckout) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: PreloveColors.primary),
            SizedBox(height: 14),
            Text(
              'Memuat data checkout...',
              style: TextStyle(
                color: PreloveColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    // 2. Error State
    if (provider.hasCheckoutFatalError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFFDC2626),
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Gagal Memuat Checkout',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.checkoutErrorMessage ??
                    'Terjadi kesalahan saat menghubungi server.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => provider.loadCheckoutData(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Coba Lagi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Empty State
    if (provider.isCheckoutEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: PreloveColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: PreloveColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Belum Ada Produk untuk Checkout',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih barang dari Keranjang Belanja untuk melanjutkan checkout, atau cek pesanan Anda di tab Riwayat Pesanan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (onOpenOrdersTab != null) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: onOpenOrdersTab,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PreloveColors.primary,
                    side: const BorderSide(color: PreloveColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text(
                    'Lihat Riwayat Pesanan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 4. Loaded Checkout Form
    final breakdown = provider.costBreakdown;
    final selectedCourier = provider.selectedCourier;
    final serviceFeePercent = (breakdown.serviceFeeRate * 100).round();
    final taxPercent = (breakdown.taxRate * 100).round();

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: PreloveColors.primary,
            onRefresh: () => provider.loadCheckoutData(silent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              children: [
                // Section 1: Shipping Address
                _SectionCard(
                  title: 'Alamat Pengiriman',
                  icon: Icons.location_on_outlined,
                  trailing: TextButton.icon(
                    onPressed: provider.isSubmittingOrder
                        ? null
                        : () => _openAddAddressSheet(context),
                    style: TextButton.styleFrom(
                      foregroundColor: PreloveColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add_location_alt_outlined, size: 16),
                    label: Text(
                      provider.addresses.isEmpty
                          ? 'Tambah Alamat'
                          : 'Alamat Baru',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  child: provider.addresses.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: Color(0xFFB45309),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Belum ada alamat pengiriman tersimpan. Tambahkan alamat tujuan agar dapat membuat pesanan.',
                                  style: TextStyle(
                                    color: Color(0xFF92400E),
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: provider.addresses.map((address) {
                            final selected =
                                provider.selectedAddress?.id == address.id;
                            return _SelectableTile(
                              selected: selected,
                              onTap: provider.isSubmittingOrder
                                  ? null
                                  : () => provider.selectAddress(address),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          address.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: PreloveColors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    address.phone.isNotEmpty
                                        ? '${address.recipientName} • ${address.phone}'
                                        : address.recipientName,
                                    style: const TextStyle(
                                      color: PreloveColors.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    address.city.isNotEmpty
                                        ? '${address.address}, ${address.city}'
                                        : address.address,
                                    style: const TextStyle(
                                      color: PreloveColors.textSecondary,
                                      fontSize: 12.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 12),

                // Section 2: Products Summary
                _SectionCard(
                  title: 'Produk Dipesan (${provider.checkoutItems.length})',
                  icon: Icons.shopping_bag_outlined,
                  child: Column(
                    children: provider.checkoutItems
                        .map((item) => _CheckoutItemRow(item: item))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),

                // Section 3: Courier Selection (RajaOngkir Komerce)
                _SectionCard(
                  title: 'Pilih Kurir Pengiriman',
                  icon: Icons.local_shipping_outlined,
                  trailing: provider.isCalculatingShipping
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: PreloveColors.primary,
                          ),
                        )
                      : TextButton.icon(
                          onPressed: provider.isSubmittingOrder
                              ? null
                              : provider.refreshShippingRates,
                          style: TextButton.styleFrom(
                            foregroundColor: PreloveColors.primary,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.sync_rounded, size: 15),
                          label: const Text(
                            'Hitung Ongkir',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (provider.shippingStatusMessage != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: provider.isLiveShippingRate
                                ? PreloveColors.negoBg
                                : PreloveColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            provider.shippingStatusMessage!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: provider.isLiveShippingRate
                                  ? PreloveColors.negoText
                                  : PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      ...provider.availableCouriers.map((courier) {
                        final selected =
                            provider.selectedCourier?.displayLabel ==
                                courier.displayLabel;
                        return _SelectableTile(
                          selected: selected,
                          onTap: provider.isSubmittingOrder
                              ? null
                              : () => provider.selectCourier(courier),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      courier.displayLabel,
                                      style: const TextStyle(
                                        color: PreloveColors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      courier.estimatedDays,
                                      style: const TextStyle(
                                        color: PreloveColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatRupiah(courier.cost),
                                style: const TextStyle(
                                  color: PreloveColors.primary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Section 4: Payment Method (Midtrans vs Dompet User)
                _SectionCard(
                  title: 'Metode Pembayaran',
                  icon: Icons.payments_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SelectableTile(
                        selected: provider.paymentMethod ==
                            CheckoutPaymentMethod.midtrans,
                        onTap: provider.isSubmittingOrder
                            ? null
                            : () => provider.selectPaymentMethod(
                                  CheckoutPaymentMethod.midtrans,
                                ),
                        child: const Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Midtrans (QRIS / Virtual Account)',
                                    style: TextStyle(
                                      color: PreloveColors.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'QRIS, GoPay, BCA/BRI/Mandiri/BNI VA',
                                    style: TextStyle(
                                      color: PreloveColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _SelectableTile(
                        selected: provider.paymentMethod ==
                            CheckoutPaymentMethod.userWallet,
                        onTap: provider.isSubmittingOrder
                            ? null
                            : () => provider.selectPaymentMethod(
                                  CheckoutPaymentMethod.userWallet,
                                ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Saldo Dompet User (PrelovePay)',
                                    style: TextStyle(
                                      color: PreloveColors.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Saldo tersedia: ${formatRupiah(userWalletBalance)}',
                                    style: TextStyle(
                                      color: userWalletBalance >=
                                              breakdown.totalAmount
                                          ? PreloveColors.negoText
                                          : const Color(0xFFDC2626),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (userWalletBalance < breakdown.totalAmount &&
                                onOpenWalletTopUp != null)
                              TextButton(
                                onPressed: onOpenWalletTopUp,
                                style: TextButton.styleFrom(
                                  foregroundColor: PreloveColors.primary,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text(
                                  'Top-Up',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Section 5: Cost Breakdown
                _SectionCard(
                  title: 'Rincian Pembayaran',
                  icon: Icons.receipt_outlined,
                  child: Column(
                    children: [
                      _BreakdownRow(
                        label: 'Subtotal (${breakdown.totalQuantity} barang)',
                        value: formatRupiah(breakdown.subtotal),
                      ),
                      const SizedBox(height: 6),
                      _BreakdownRow(
                        label: selectedCourier != null
                            ? 'Ongkos Kirim (${selectedCourier.code})'
                            : 'Ongkos Kirim',
                        value: formatRupiah(breakdown.shippingCost),
                      ),
                      const SizedBox(height: 6),
                      _BreakdownRow(
                        label: 'Biaya Layanan ($serviceFeePercent%)',
                        value: formatRupiah(breakdown.serviceFee),
                      ),
                      const SizedBox(height: 6),
                      _BreakdownRow(
                        label: 'PPN ($taxPercent%)',
                        value: formatRupiah(breakdown.taxAmount),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: PreloveColors.border),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total Pembayaran',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: PreloveColors.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            formatRupiah(breakdown.totalAmount),
                            style: const TextStyle(
                              color: PreloveColors.primary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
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
        ),

        // Sticky Submit Footer
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: PreloveColors.surfaceCard,
              border: const Border(
                top: BorderSide(color: PreloveColors.border),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Total Bayar',
                        style: TextStyle(
                          color: PreloveColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        formatRupiah(breakdown.totalAmount),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PreloveColors.primary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: provider.canSubmitOrder ? onSubmitOrder : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PreloveColors.primary,
                      disabledBackgroundColor:
                          PreloveColors.primary.withValues(alpha: 0.45),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: provider.isSubmittingOrder
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Menyimpan...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            provider.paymentMethod ==
                                    CheckoutPaymentMethod.userWallet
                                ? 'Bayar dengan Dompet'
                                : 'Bayar via Midtrans',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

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
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: PreloveColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _SelectableTile extends StatelessWidget {
  const _SelectableTile({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? PreloveColors.primaryLight
                : PreloveColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? PreloveColors.primary : PreloveColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 20,
                  color: selected
                      ? PreloveColors.primary
                      : PreloveColors.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutItemRow extends StatelessWidget {
  const _CheckoutItemRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 52,
              height: 52,
              color: PreloveColors.surfaceSubtle,
              child: _buildImage(item.product.imageUrl),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.quantity}x ${formatRupiah(item.effectiveUnitPrice)}'
                  '${item.hasAgreedPrice ? ' (Harga Nego)' : ''}',
                  style: const TextStyle(
                    color: PreloveColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(item.lineTotal),
            style: const TextStyle(
              color: PreloveColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String? rawUrl) {
    final url = rawUrl?.trim();
    if (url == null || url.isEmpty) {
      return const Icon(
        Icons.shopping_bag_outlined,
        color: PreloveColors.textMuted,
        size: 22,
      );
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.shopping_bag_outlined,
          color: PreloveColors.textMuted,
          size: 22,
        ),
      );
    }
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.shopping_bag_outlined,
          color: PreloveColors.textMuted,
          size: 22,
        ),
      );
    }
    return const Icon(
      Icons.shopping_bag_outlined,
      color: PreloveColors.textMuted,
      size: 22,
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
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

class _CustomAddressDraft {
  const _CustomAddressDraft({
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.address,
    required this.city,
  });

  final String label;
  final String recipientName;
  final String phone;
  final String address;
  final String city;
}

class _AddAddressBottomSheet extends StatefulWidget {
  const _AddAddressBottomSheet();

  static Future<_CustomAddressDraft?> show(BuildContext context) {
    return showModalBottomSheet<_CustomAddressDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _AddAddressBottomSheet(),
    );
  }

  @override
  State<_AddAddressBottomSheet> createState() => _AddAddressBottomSheetState();
}

class _AddAddressBottomSheetState extends State<_AddAddressBottomSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController =
      TextEditingController(text: 'Rumah');
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    _recipientController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _CustomAddressDraft(
        label: _labelController.text.trim(),
        recipientName: _recipientController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: PreloveColors.surfaceSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: PreloveColors.primary,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PreloveColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Tambah Alamat Pengiriman',
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _labelController,
                decoration: _inputDecoration('Label Alamat', 'Rumah / Kos / Kantor'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _recipientController,
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Nama penerima wajib diisi'
                    : null,
                decoration: _inputDecoration('Nama Penerima', 'Contoh: Rica Cahyani'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _inputDecoration('Nomor HP', 'Contoh: 081234567890'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                validator: (val) => (val?.trim().length ?? 0) < 8
                    ? 'Masukkan alamat lengkap minimal 8 karakter'
                    : null,
                decoration: _inputDecoration(
                  'Alamat Lengkap',
                  'Jl. Udayana No. 10, Singaraja',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cityController,
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Kota / Kabupaten wajib diisi'
                    : null,
                decoration: _inputDecoration('Kota / Kabupaten', 'Contoh: Buleleng'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Simpan Alamat',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
