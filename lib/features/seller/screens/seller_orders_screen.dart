import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../../transaction/models/chat_models.dart';
import '../models/seller_order.dart';
import '../providers/seller_orders_provider.dart';
import '../repositories/seller_order_repository.dart';
import '../widgets/seller_order_card.dart';
import '../widgets/store_courier_settings_sheet.dart';

/// Screen 12: Pesanan Masuk, Input Nomor Resi, dan Pengaturan Kurir Toko & Mode Liburan.
/// Mengikuti arsitektur satu arah: Screen -> Provider -> Repository.
class SellerOrdersScreen extends StatelessWidget {
  const SellerOrdersScreen({
    super.key,
    this.provider,
    this.repository,
    this.initialTabIndex = 0,
  });

  final SellerOrdersProvider? provider;
  final SellerOrderRepository? repository;
  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<SellerOrdersProvider>.value(
        value: provider!,
        child: _SellerOrdersView(initialTabIndex: initialTabIndex),
      );
    }

    SellerOrdersProvider? existingProvider;
    try {
      existingProvider =
          Provider.of<SellerOrdersProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return _SellerOrdersView(initialTabIndex: initialTabIndex);
    }

    return ChangeNotifierProvider<SellerOrdersProvider>(
      create: (_) => SellerOrdersProvider(
        repository: repository ?? SupabaseSellerOrderRepository(),
      )..loadInitialData(),
      child: _SellerOrdersView(initialTabIndex: initialTabIndex),
    );
  }
}

class _SellerOrdersView extends StatelessWidget {
  const _SellerOrdersView({required this.initialTabIndex});

  final int initialTabIndex;

  Future<void> _handlePackOrder(
    BuildContext context,
    SellerOrdersProvider provider,
    SellerOrder order,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Kemas Pesanan?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        content: Text(
          'Tandai pesanan ${order.invoiceCode} (${order.displayProductTitle}) sebagai Dikemas?',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: PreloveColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Kemas'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await provider.markOrderAsPacked(order);
    if (!context.mounted) return;

    if (success) {
      _showSnackBar(
        context,
        provider.actionSuccessMessage ?? 'Pesanan ditandai sebagai Dikemas.',
      );
    } else {
      _showSnackBar(
        context,
        provider.actionErrorMessage ?? 'Gagal mengemas pesanan.',
        isError: true,
      );
    }
  }

  Future<void> _handleCancelOrder(
    BuildContext context,
    SellerOrdersProvider provider,
    SellerOrder order,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Batalkan Pesanan?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        content: Text(
          'Pesanan ${order.invoiceCode} (${order.displayProductTitle}) akan dibatalkan, stok dikembalikan, dan dana pembeli (${formatRupiah(order.totalAmount)}) otomatis dikembalikan ke Dompet User.',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await provider.cancelOrder(order);
    if (!context.mounted) return;

    if (success) {
      _showSnackBar(
        context,
        provider.actionSuccessMessage ??
            'Pesanan dibatalkan dan dana dikembalikan ke pembeli.',
      );
    } else {
      _showSnackBar(
        context,
        provider.actionErrorMessage ?? 'Gagal membatalkan pesanan.',
        isError: true,
      );
    }
  }

  Future<void> _handleTrackingDialog(
    BuildContext context,
    SellerOrdersProvider provider,
    SellerOrder order,
  ) async {
    final isEdit = order.status == SellerOrderStatus.shipped;

    final submittedResi = await showDialog<String>(
      context: context,
      builder: (_) => _TrackingInputDialog(
        order: order,
        isEdit: isEdit,
      ),
    );

    if (submittedResi == null || !context.mounted) return;

    final success = await provider.submitTrackingAndShip(
      order: order,
      trackingNumber: submittedResi,
    );
    if (!context.mounted) return;

    if (success) {
      _showSnackBar(
        context,
        provider.actionSuccessMessage ?? 'Nomor resi berhasil disimpan.',
      );
    } else {
      _showSnackBar(
        context,
        provider.actionErrorMessage ?? 'Gagal menyimpan nomor resi.',
        isError: true,
      );
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFDC2626) : null,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = initialTabIndex.clamp(0, 1);

    return Consumer<SellerOrdersProvider>(
      builder: (context, provider, _) {
        return DefaultTabController(
          length: 2,
          initialIndex: safeIndex,
          child: Scaffold(
            backgroundColor: PreloveColors.surfaceSubtle,
            appBar: AppBar(
              backgroundColor: PreloveColors.background,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: const Text(
                'Pesanan & Kurir Toko',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: PreloveColors.textPrimary,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed:
                      provider.isLoadingOrders ? null : provider.loadInitialData,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: PreloveColors.textPrimary,
                  ),
                ),
              ],
              bottom: const TabBar(
                labelColor: PreloveColors.primary,
                unselectedLabelColor: PreloveColors.textSecondary,
                indicatorColor: PreloveColors.primary,
                indicatorWeight: 2.5,
                labelStyle: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(text: 'Pesanan Masuk'),
                  Tab(text: 'Kurir & Toko'),
                ],
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  if (provider.storeSettings.isVacationMode)
                    _VacationTopBanner(
                      note: provider.storeSettings.vacationNote,
                    ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildOrdersTab(context, provider),
                        const StoreCourierSettingsPanel(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrdersTab(
    BuildContext context,
    SellerOrdersProvider provider,
  ) {
    if (provider.isLoadingOrders && provider.allOrders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Memuat pesanan masuk...',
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

    if (provider.ordersErrorMessage != null && provider.allOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Pesanan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PreloveColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.ordersErrorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: PreloveColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: provider.loadOrders,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = provider.filteredOrders;

    return Column(
      children: [
        if (provider.isLoadingOrders)
          const LinearProgressIndicator(
            minHeight: 2,
            color: PreloveColors.primary,
            backgroundColor: PreloveColors.primaryLight,
          ),
        _OrdersSummaryAndFilter(provider: provider),
        if (provider.ordersErrorMessage != null)
          _InlineErrorBanner(
            message: provider.ordersErrorMessage!,
            onRetry: provider.loadOrders,
          ),
        Expanded(
          child: RefreshIndicator(
            color: PreloveColors.primary,
            onRefresh: provider.loadOrders,
            child: provider.allOrders.isEmpty
                ? _EmptyOrdersState(
                    icon: Icons.inbox_outlined,
                    title: 'Belum ada pesanan masuk',
                    subtitle:
                        'Pesanan dari pembeli untuk produk toko Anda akan tampil di sini.',
                    actionLabel: 'Muat Ulang',
                    onAction: provider.loadOrders,
                  )
                : filtered.isEmpty
                    ? _EmptyOrdersState(
                        icon: Icons.filter_list_off_rounded,
                        title: 'Tidak ada pesanan pada status ini',
                        subtitle:
                            'Coba pilih filter status lain atau tampilkan semua pesanan.',
                        actionLabel: 'Tampilkan Semua',
                        onAction: () => provider.setStatusFilter(null),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = filtered[index];
                          return SellerOrderCard(
                            order: order,
                            isProcessing: provider.isOrderProcessing(order.id),
                            onPackTap: () =>
                                _handlePackOrder(context, provider, order),
                            onTrackingTap: () => _handleTrackingDialog(
                              context,
                              provider,
                              order,
                            ),
                            onCancelTap: () => _handleCancelOrder(
                              context,
                              provider,
                              order,
                            ),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}

class _VacationTopBanner extends StatelessWidget {
  const _VacationTopBanner({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEF3C7),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.beach_access_outlined,
            size: 17,
            color: Color(0xFFB45309),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note.trim().isNotEmpty
                  ? 'Mode Liburan Aktif: ${note.trim()}'
                  : 'Mode Liburan Aktif — toko ditandai sedang libur.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersSummaryAndFilter extends StatelessWidget {
  const _OrdersSummaryAndFilter({required this.provider});

  final SellerOrdersProvider provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              _OrderStatBox(label: 'Total', count: provider.totalCount),
              const SizedBox(width: 8),
              _OrderStatBox(
                label: 'Menunggu',
                count: provider.pendingCount,
                accentColor: const Color(0xFFB45309),
              ),
              const SizedBox(width: 8),
              _OrderStatBox(
                label: 'Dikemas',
                count: provider.packedCount,
                accentColor: const Color(0xFF1D4ED8),
              ),
              const SizedBox(width: 8),
              _OrderStatBox(
                label: 'Dikirim',
                count: provider.shippedCount,
                accentColor: const Color(0xFF6D28D9),
              ),
              const SizedBox(width: 8),
              _OrderStatBox(
                label: 'Selesai',
                count: provider.completedCount,
                accentColor: PreloveColors.negoText,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _OrderFilterChip(
                  label: 'Semua (${provider.totalCount})',
                  selected: provider.statusFilter == null,
                  onTap: () => provider.setStatusFilter(null),
                ),
                for (final status in SellerOrderStatus.values) ...[
                  const SizedBox(width: 8),
                  _OrderFilterChip(
                    label: '${status.label} (${provider.countForStatus(status)})',
                    selected: provider.statusFilter == status,
                    onTap: () => provider.setStatusFilter(status),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderStatBox extends StatelessWidget {
  const _OrderStatBox({
    required this.label,
    required this.count,
    this.accentColor = PreloveColors.textPrimary,
  });

  final String label;
  final int count;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: PreloveColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PreloveColors.border),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: PreloveColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderFilterChip extends StatelessWidget {
  const _OrderFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? PreloveColors.primary : PreloveColors.textSecondary,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: PreloveColors.primaryLight,
      backgroundColor: PreloveColors.surfaceSubtle,
      side: BorderSide(
        color: selected ? PreloveColors.primary : PreloveColors.border,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEE2E2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: Color(0xFFB91C1C),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF991B1B),
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF991B1B),
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersState extends StatelessWidget {
  const _EmptyOrdersState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      children: [
        Icon(icon, size: 52, color: PreloveColors.textMuted),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton(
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
        ),
      ],
    );
  }
}

class _TrackingInputDialog extends StatefulWidget {
  const _TrackingInputDialog({
    required this.order,
    required this.isEdit,
  });

  final SellerOrder order;
  final bool isEdit;

  @override
  State<_TrackingInputDialog> createState() => _TrackingInputDialogState();
}

class _TrackingInputDialogState extends State<_TrackingInputDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.order.trackingNumber ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEdit ? 'Ubah Nomor Resi' : 'Input Resi & Kirim',
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: PreloveColors.textPrimary,
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.order.invoiceCode} • ${widget.order.displayCourier}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: PreloveColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Nomor Resi Pengiriman',
                hintText: 'Contoh: JNE1234567890',
                filled: true,
                fillColor: PreloveColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Nomor resi wajib diisi.';
                }
                if (trimmed.length < 5) {
                  return 'Nomor resi minimal 5 karakter.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: PreloveColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          child: Text(widget.isEdit ? 'Simpan Resi' : 'Kirim Pesanan'),
        ),
      ],
    );
  }
}
