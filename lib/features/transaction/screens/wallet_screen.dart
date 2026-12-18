import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth_profile/providers/profile_provider.dart';
import '../../../models/product.dart';
import '../data/midtrans_payment_service.dart';
import '../models/chat_models.dart';
import '../models/wallet_models.dart';
import '../providers/wallet_provider.dart';
import '../widgets/midtrans_payment_sheet.dart';
import '../widgets/wallet_action_sheets.dart';
import '../widgets/wallet_balance_card.dart';
import '../widgets/wallet_mutation_tile.dart';

/// Screen 13: Dompet & Mutasi Saldo.
///
/// Follows unidirectional architecture:
/// `WalletScreen -> WalletProvider -> WalletRepository`.
class WalletScreen extends StatelessWidget {
  const WalletScreen({
    super.key,
    this.provider,
    this.isSeller,
  });

  final WalletProvider? provider;
  final bool? isSeller;

  @override
  Widget build(BuildContext context) {
    final injectedProvider = provider;
    if (injectedProvider != null) {
      return ChangeNotifierProvider<WalletProvider>.value(
        value: injectedProvider,
        child: _WalletScreenView(isSeller: isSeller),
      );
    }

    WalletProvider? existingProvider;
    try {
      existingProvider = Provider.of<WalletProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return _WalletScreenView(isSeller: isSeller);
    }

    return ChangeNotifierProvider<WalletProvider>(
      create: (_) => WalletProvider(),
      child: _WalletScreenView(isSeller: isSeller),
    );
  }
}

class _WalletScreenView extends StatefulWidget {
  const _WalletScreenView({this.isSeller});

  final bool? isSeller;

  @override
  State<_WalletScreenView> createState() => _WalletScreenViewState();
}

class _WalletScreenViewState extends State<_WalletScreenView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WalletProvider>().loadWallet();
    });
  }

  Future<void> _handleTopUp() async {
    final submission = await TopUpBottomSheet.show(context);
    if (!mounted || submission == null) return;

    final midtransService = MidtransPaymentService();
    final paymentResult = await MidtransPaymentSheet.show(
      context,
      title: 'Isi Saldo Dompet',
      orderId: midtransService.generateOrderId('TOPUP'),
      amount: submission.amount,
      service: midtransService,
    );
    if (!mounted || paymentResult == null) return;

    final created = await context.read<WalletProvider>().submitTopUp(
          amount: submission.amount,
          paymentMethod: paymentResult.displayMethod,
          note: submission.note ?? 'Midtrans Ref: ${paymentResult.orderId}',
        );
    if (!mounted || created == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Top-up ${formatRupiah(created.amount)} via ${paymentResult.displayMethod} berhasil ditambahkan!',
        ),
        backgroundColor: PreloveColors.negoText,
      ),
    );
  }

  bool _canAccessSellerWallet(BuildContext context, {bool listen = false}) {
    if (widget.isSeller != null) {
      return widget.isSeller!;
    }
    try {
      return Provider.of<ProfileProvider>(context, listen: listen)
              .profile
              ?.isSellerOrAdmin ??
          false;
    } on ProviderNotFoundException {
      return false;
    }
  }

  Future<void> _handleWithdraw() async {
    final provider = context.read<WalletProvider>();
    final canAccessSeller = _canAccessSellerWallet(context);
    final effectiveScope =
        canAccessSeller ? provider.selectedScope : WalletScope.user;
    final activeBalance = effectiveScope == WalletScope.user
        ? provider.userBalance
        : provider.sellerBalance;

    final submission = await WithdrawBottomSheet.show(
      context,
      activeBalance: activeBalance,
    );
    if (!mounted || submission == null) return;

    final created = await provider.submitWithdrawal(
      amount: submission.amount,
      bankName: submission.bankName,
      accountNumber: submission.accountNumber,
      accountHolder: submission.accountHolder,
      scope: effectiveScope,
    );
    if (!mounted || created == null) return;

    final netReceived = submission.amount - 2500;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Penarikan ${formatRupiah(submission.amount)} (diterima ${formatRupiah(netReceived)} setelah potongan bank) ke ${submission.bankName} diproses.',
        ),
        backgroundColor: PreloveColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = context.watch<WalletProvider>();
    final canAccessSellerWallet = _canAccessSellerWallet(context, listen: true);
    if (!canAccessSellerWallet &&
        walletProvider.selectedScope != WalletScope.user) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<WalletProvider>().setScope(WalletScope.user);
      });
    }

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: PreloveColors.border),
        ),
        title: const Text(
          'Dompet & Mutasi Saldo',
          style: TextStyle(
            color: PreloveColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: walletProvider.isLoading
                ? null
                : () => walletProvider.loadWallet(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang saldo',
          ),
        ],
      ),
      body: Column(
        children: [
          if (walletProvider.actionErrorMessage != null)
            _WalletActionErrorBanner(
              message: walletProvider.actionErrorMessage!,
              onDismiss: walletProvider.clearActionError,
            ),
          Expanded(
            child: _buildBody(
              walletProvider,
              canAccessSellerWallet: canAccessSellerWallet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    WalletProvider provider, {
    required bool canAccessSellerWallet,
  }) {
    // 1. Loading State
    if (provider.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: PreloveColors.primary),
            SizedBox(height: 14),
            Text(
              'Memuat saldo & mutasi dompet...',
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
    if (provider.hasFatalError) {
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
                'Gagal Memuat Dompet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.errorMessage ??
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
                onPressed: () => provider.loadWallet(),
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

    // 3. Loaded View (with Empty State inside mutation list when empty)
    final filtered = provider.filteredMutations;
    final effectiveScope =
        canAccessSellerWallet ? provider.selectedScope : WalletScope.user;
    final activeBalance = effectiveScope == WalletScope.user
        ? provider.userBalance
        : provider.sellerBalance;
    final pendingBalance =
        effectiveScope == WalletScope.user ? 0 : provider.pendingBalance;

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => provider.loadWallet(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          if (canAccessSellerWallet) ...[
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(
                      'Dompet User (${formatRupiah(provider.userBalance)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: effectiveScope == WalletScope.user,
                    showCheckmark: false,
                    selectedColor: PreloveColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: effectiveScope == WalletScope.user
                          ? Colors.white
                          : PreloveColors.textPrimary,
                    ),
                    onSelected: (_) => provider.setScope(WalletScope.user),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(
                      'Dompet Seller (${formatRupiah(provider.sellerBalance)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: effectiveScope == WalletScope.seller,
                    showCheckmark: false,
                    selectedColor: PreloveColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: effectiveScope == WalletScope.seller
                          ? Colors.white
                          : PreloveColors.textPrimary,
                    ),
                    onSelected: (_) => provider.setScope(WalletScope.seller),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          WalletBalanceCard(
            scopeLabel: effectiveScope == WalletScope.user
                ? 'Dompet User (PrelovePay)'
                : 'Dompet Seller (Hasil Penjualan)',
            activeBalance: activeBalance,
            pendingBalance: pendingBalance,
            totalCredit: provider.totalCredit,
            totalDebit: provider.totalDebit,
            hideBalance: provider.hideBalance,
            isBusy: provider.isSubmitting,
            onToggleHideBalance: provider.toggleHideBalance,
            onTapTopUp:
                effectiveScope == WalletScope.user ? _handleTopUp : null,
            onTapWithdraw: _handleWithdraw,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Riwayat Mutasi Saldo',
                  style: TextStyle(
                    color: PreloveColors.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${filtered.length} transaksi',
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: WalletMutationFilter.values.map((filter) {
                final selected = provider.selectedFilter == filter;
                final count = provider.countForFilter(filter);
                final label =
                    count > 0 ? '${filter.label} ($count)' : filter.label;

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
                    backgroundColor: PreloveColors.surfaceCard,
                    side: BorderSide(
                      color: selected
                          ? PreloveColors.primary
                          : PreloveColors.border,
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
          const SizedBox(height: 12),
          if (provider.isEmpty)
            _WalletEmptyMutationState(
              filter: provider.selectedFilter,
              onResetFilter: () => provider.setFilter(WalletMutationFilter.all),
              onTapTopUp: _handleTopUp,
            )
          else
            ...filtered.map(
              (mutation) => WalletMutationTile(
                mutation: mutation,
                hideAmount: provider.hideBalance,
              ),
            ),
        ],
      ),
    );
  }
}

class _WalletEmptyMutationState extends StatelessWidget {
  const _WalletEmptyMutationState({
    required this.filter,
    required this.onResetFilter,
    required this.onTapTopUp,
  });

  final WalletMutationFilter filter;
  final VoidCallback onResetFilter;
  final VoidCallback onTapTopUp;

  @override
  Widget build(BuildContext context) {
    final isFiltered = filter != WalletMutationFilter.all;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: PreloveColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: PreloveColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isFiltered
                ? 'Belum Ada Mutasi ${filter.label}'
                : 'Belum Ada Mutasi Saldo',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PreloveColors.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Tidak ditemukan transaksi bertipe ${filter.label.toLowerCase()} pada akun Anda.'
                : 'Mutasi dana hasil penjualan, pembelian pesanan, top-up, dan penarikan saldo akan tercatat otomatis di sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PreloveColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          if (isFiltered)
            OutlinedButton(
              onPressed: onResetFilter,
              style: OutlinedButton.styleFrom(
                foregroundColor: PreloveColors.primary,
                side: const BorderSide(color: PreloveColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Tampilkan Semua Mutasi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: onTapTopUp,
              style: ElevatedButton.styleFrom(
                backgroundColor: PreloveColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text(
                'Top-Up Saldo Sekarang',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _WalletActionErrorBanner extends StatelessWidget {
  const _WalletActionErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFEF2F2),
        border: Border(
          bottom: BorderSide(color: Color(0xFFFECACA)),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: Color(0xFF991B1B),
            ),
            tooltip: 'Tutup pesan error',
          ),
        ],
      ),
    );
  }
}
