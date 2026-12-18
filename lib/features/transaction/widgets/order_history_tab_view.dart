import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../../catalog/repositories/review_repository.dart';
import '../models/chat_models.dart';
import '../models/order_models.dart';
import '../providers/checkout_order_provider.dart';

/// Order History tab with status filters:
/// Semua, Belum Bayar, Dikemas, Dikirim, Selesai.
class OrderHistoryTabView extends StatefulWidget {
  const OrderHistoryTabView({
    super.key,
    required this.provider,
    required this.onMarkCompleted,
    required this.onCancelOrder,
  });

  final CheckoutOrderProvider provider;
  final ValueChanged<OrderRecord> onMarkCompleted;
  final ValueChanged<OrderRecord> onCancelOrder;

  @override
  State<OrderHistoryTabView> createState() => _OrderHistoryTabViewState();
}

class _OrderHistoryTabViewState extends State<OrderHistoryTabView> {
  final Set<String> _reviewedOrderIds = <String>{};

  @override
  void initState() {
    super.initState();
    _loadReviewedOrderIds();
  }

  Future<void> _loadReviewedOrderIds() async {
    final ids = await ReviewRepository().fetchReviewedOrderIds();
    if (!mounted || ids.isEmpty) return;
    setState(() => _reviewedOrderIds.addAll(ids));
  }

  Future<void> _handleReviewOrder(OrderRecord order) async {
    final result = await showDialog<({int rating, String comment})>(
      context: context,
      builder: (_) => _ReviewOrderDialog(productTitle: order.productTitle),
    );
    if (!mounted || result == null) return;

    try {
      await ReviewRepository().submitReview(
        orderId: order.id,
        productId: order.productId,
        sellerId: order.sellerId,
        rating: result.rating,
        comment: result.comment,
      );
      if (!mounted) return;
      setState(() => _reviewedOrderIds.add(order.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terima kasih! Ulasan Anda berhasil disimpan.'),
          backgroundColor: PreloveColors.negoText,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim ulasan. Coba lagi nanti.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StatusFilterBar(provider: widget.provider),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final provider = widget.provider;
    // 1. Loading State
    if (provider.isLoadingOrders) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: PreloveColors.primary),
            SizedBox(height: 14),
            Text(
              'Memuat riwayat pesanan...',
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
    if (provider.hasOrdersFatalError) {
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
                'Gagal Memuat Riwayat Pesanan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.ordersErrorMessage ??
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
                onPressed: () => provider.loadOrders(),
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
    if (provider.isOrdersEmpty) {
      final isFiltered = provider.selectedFilter != OrderStatusFilter.all;
      final filterLabel = provider.selectedFilter.label;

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
                  Icons.receipt_long_outlined,
                  color: PreloveColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isFiltered
                    ? 'Belum Ada Pesanan "$filterLabel"'
                    : 'Belum Ada Riwayat Pesanan',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isFiltered
                    ? 'Tidak ada pesanan dengan status $filterLabel saat ini.'
                    : 'Pesanan yang Anda buat melalui halaman Checkout akan muncul di sini.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (isFiltered) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => provider.setFilter(OrderStatusFilter.all),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PreloveColors.primary,
                    side: const BorderSide(color: PreloveColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Tampilkan Semua Pesanan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 4. Loaded Order History List
    final orders = provider.filteredOrders;

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => provider.loadOrders(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return _OrderHistoryCard(
            order: order,
            isUpdating: provider.updatingOrderId == order.id,
            isReviewed: _reviewedOrderIds.contains(order.id),
            onMarkCompleted: order.status == OrderStatus.shipped
                ? () => widget.onMarkCompleted(order)
                : null,
            onCancelOrder: (order.status == OrderStatus.pending ||
                    order.status == OrderStatus.packed)
                ? () => widget.onCancelOrder(order)
                : null,
            onReviewOrder: order.status == OrderStatus.completed
                ? () => _handleReviewOrder(order)
                : null,
          );
        },
      ),
    );
  }
}

class _StatusFilterBar extends StatelessWidget {
  const _StatusFilterBar({required this.provider});

  final CheckoutOrderProvider provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        color: PreloveColors.background,
        border: Border(
          bottom: BorderSide(color: PreloveColors.border),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: OrderStatusFilter.values.map((filter) {
            final selected = provider.selectedFilter == filter;
            final count = provider.countForFilter(filter);
            final label = count > 0 ? '${filter.label} ($count)' : filter.label;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : PreloveColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                selected: selected,
                showCheckmark: false,
                selectedColor: PreloveColors.primary,
                backgroundColor: PreloveColors.surfaceSubtle,
                side: BorderSide(
                  color: selected ? PreloveColors.primary : PreloveColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                onSelected: (_) => provider.setFilter(filter),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _OrderHistoryCard extends StatelessWidget {
  const _OrderHistoryCard({
    required this.order,
    required this.isUpdating,
    this.isReviewed = false,
    this.onMarkCompleted,
    this.onCancelOrder,
    this.onReviewOrder,
  });

  final OrderRecord order;
  final bool isUpdating;
  final bool isReviewed;
  final VoidCallback? onMarkCompleted;
  final VoidCallback? onCancelOrder;
  final VoidCallback? onReviewOrder;

  @override
  Widget build(BuildContext context) {
    final (Color badgeBg, Color badgeText) = switch (order.status) {
      OrderStatus.pending => (
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
        ),
      OrderStatus.packed => (
          const Color(0xFFDBEAFE),
          const Color(0xFF1D4ED8),
        ),
      OrderStatus.shipped => (
          const Color(0xFFEDE9FE),
          const Color(0xFF6D28D9),
        ),
      OrderStatus.completed => (
          PreloveColors.negoBg,
          PreloveColors.negoText,
        ),
      OrderStatus.cancelled => (
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
        ),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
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
                        color: PreloveColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(order.createdAt),
                      style: const TextStyle(
                        color: PreloveColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.status.label,
                  style: TextStyle(
                    color: badgeText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: PreloveColors.border),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 56,
                  height: 56,
                  color: PreloveColors.surfaceSubtle,
                  child: _buildThumbnail(order.productImageUrl),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PreloveColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (order.sellerName != null &&
                        order.sellerName!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Penjual: ${order.sellerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PreloveColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (order.courier != null &&
                            order.courier!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: PreloveColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: PreloveColors.border),
                            ),
                            child: Text(
                              'Kurir: ${order.courier}',
                              style: const TextStyle(
                                color: PreloveColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (order.trackingNumber != null &&
                            order.trackingNumber!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Resi: ${order.trackingNumber}',
                              style: const TextStyle(
                                color: Color(0xFF6D28D9),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: PreloveColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  order.shippingAddress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: PreloveColors.border),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Pesanan',
                      style: TextStyle(
                        color: PreloveColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      formatRupiah(order.totalAmount),
                      style: const TextStyle(
                        color: PreloveColors.primary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (onMarkCompleted != null)
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: isUpdating ? null : onMarkCompleted,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PreloveColors.negoText,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      isUpdating ? 'Menyimpan...' : 'Pesanan Diterima',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else if (onCancelOrder != null)
                SizedBox(
                  height: 36,
                  child: OutlinedButton(
                    onPressed: isUpdating ? null : onCancelOrder,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      isUpdating ? 'Memproses...' : 'Batalkan',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else if (onReviewOrder != null)
                SizedBox(
                  height: 36,
                  child: isReviewed
                      ? OutlinedButton.icon(
                          onPressed: null,
                          icon: const Icon(Icons.star_rounded, size: 16),
                          label: const Text(
                            'Sudah Diulas',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: isUpdating ? null : onReviewOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.star_rounded, size: 16),
                          label: const Text(
                            'Beri Ulasan',
                            style: TextStyle(
                              fontSize: 12.5,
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

  Widget _buildThumbnail(String? rawUrl) {
    final url = rawUrl?.trim();
    if (url == null || url.isEmpty) {
      return const Icon(
        Icons.shopping_bag_outlined,
        color: PreloveColors.textMuted,
        size: 24,
      );
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.shopping_bag_outlined,
          color: PreloveColors.textMuted,
          size: 24,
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
          size: 24,
        ),
      );
    }
    return const Icon(
      Icons.shopping_bag_outlined,
      color: PreloveColors.textMuted,
      size: 24,
    );
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $hh:$mm';
  }
}

class _ReviewOrderDialog extends StatefulWidget {
  const _ReviewOrderDialog({required this.productTitle});

  final String productTitle;

  @override
  State<_ReviewOrderDialog> createState() => _ReviewOrderDialogState();
}

class _ReviewOrderDialogState extends State<_ReviewOrderDialog> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Beri Ulasan Produk',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: PreloveColors.textPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.productTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              return IconButton(
                onPressed: () => setState(() => _rating = star),
                icon: Icon(
                  star <= _rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 32,
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _commentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Tulis pengalaman belanja Anda (opsional)...',
              filled: true,
              fillColor: PreloveColors.surfaceSubtle,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop((
            rating: _rating,
            comment: _commentController.text.trim(),
          )),
          style: ElevatedButton.styleFrom(
            backgroundColor: PreloveColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          child: const Text('Kirim Ulasan'),
        ),
      ],
    );
  }
}
