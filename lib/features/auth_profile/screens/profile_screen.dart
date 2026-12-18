import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../../catalog/screens/admin_dashboard_screen.dart';
import '../../catalog/screens/wishlist_screen.dart';
import '../../seller/screens/seller_catalog_screen.dart';
import '../../seller/screens/seller_orders_screen.dart';
import '../../seller/screens/seller_verification_screen.dart';
import '../../transaction/models/chat_models.dart';
import '../../transaction/providers/wallet_provider.dart';
import '../../transaction/screens/checkout_order_screen.dart';
import '../../transaction/screens/wallet_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import 'login_screen.dart';
import 'profile_settings_screen.dart';
import 'shipping_address_screen.dart';

/// Screen 3: Pengaturan Profil Akun, Alamat Pengiriman (GPS + Manual),
/// Ubah Kata Sandi, Pintasan Akun & Dashboard Toko, serta About Tim.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const List<Map<String, String>> _teamMembers = [
    {
      'name': 'Dewa Putu Bagus Mahadinata',
      'nim': '2415051023',
      'screens':
          'Screen 1: Login \u2022 Screen 2: Registrasi \u2022 Screen 3: Profil, Alamat GPS & About Tim',
    },
    {
      'name': 'I Made Duta Aryawan',
      'nim': '2415051044',
      'screens':
          'Screen 4: Beranda & Katalog \u2022 Screen 5: Pencarian & Filter \u2022 Screen 6: Detail & Wishlist',
    },
    {
      'name': 'I Kadek Rica Cahyani',
      'nim': '2415051026',
      'screens':
          'Screen 7: Chat & Nego \u2022 Screen 8: Keranjang \u2022 Screen 9: Checkout & Pesanan',
    },
    {
      'name': 'Derren Wardhana',
      'nim': '2415051073',
      'screens':
          'Screen 10: Dashboard Toko \u2022 Screen 11: Tambah/Edit Produk \u2022 Screen 12: Pesanan Masuk & Kurir',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialProfile();
    });
  }

  Future<void> _loadInitialProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    WalletProvider? walletProvider;
    try {
      walletProvider = Provider.of<WalletProvider>(context, listen: false);
    } on ProviderNotFoundException {
      walletProvider = null;
    }

    await Future.wait([
      profileProvider.loadProfile(),
      if (walletProvider != null) walletProvider.loadWallet(silent: true),
    ]);
  }

  Future<void> _logout() async {
    context.read<ProfileProvider>().reset();
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Hapus Akun Permanen?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFFB91C1C),
          ),
        ),
        content: const Text(
          'Seluruh data profil, produk, riwayat chat, dan transaksi Anda akan dihapus permanen dan tidak dapat dipulihkan.',
          style: TextStyle(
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
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Hapus Akun'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final deleted = await authProvider.deleteAccount();
    if (!mounted) return;

    if (!deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Gagal menghapus akun.'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      return;
    }

    profileProvider.reset();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  String _roleBadgeLabel(String? role) {
    switch (role) {
      case 'admin':
        return 'ADMIN';
      case 'seller':
        return 'PENJUAL';
      default:
        return 'USER';
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    final profile = profileProvider.profile;
    final isLoading = profileProvider.isLoading;
    final isSaving = profileProvider.isSaving;
    final isUpdatingPassword = authProvider.isLoading;
    final email = profile?.email ?? authProvider.currentUser?.email ?? '-';
    final avatarUrl = profile?.avatarUrl;

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        title: const Text(
          'Akun & Profil',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        backgroundColor: PreloveColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: isLoading && profile == null
          ? const Center(
              child: CircularProgressIndicator(color: PreloveColors.primary),
            )
          : (profile == null && profileProvider.errorMessage != null)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 48,
                          color: PreloveColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          profileProvider.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadInitialProfile,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PreloveColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Kartu Header Profil (Avatar + Nama + Badge PENJUAL)
                          _SectionCard(
                            child: Row(
                              children: [
                                Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 28,
                                      backgroundColor: PreloveColors.primary,
                                      backgroundImage: (avatarUrl != null &&
                                              avatarUrl.isNotEmpty)
                                          ? NetworkImage(avatarUrl)
                                          : null,
                                      child: (avatarUrl == null ||
                                              avatarUrl.isEmpty)
                                          ? Text(
                                              (profile?.fullName.isNotEmpty ??
                                                      false)
                                                  ? profile!.fullName[0]
                                                      .toUpperCase()
                                                  : 'P',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            )
                                          : null,
                                    ),
                                    if (profileProvider.isUploadingAvatar)
                                      const Positioned.fill(
                                        child: CircleAvatar(
                                          backgroundColor: Colors.black45,
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile?.fullName.isNotEmpty ?? false
                                            ? profile!.fullName
                                            : 'Pengguna Prelove.id',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: PreloveColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF3C7),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              _roleBadgeLabel(profile?.role),
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFFB45309),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color:
                                                    PreloveColors.textSecondary,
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
                          ),
                          const SizedBox(height: 14),

                          // Kartu Dompet & Saldo (Menonjol)
                          Builder(
                            builder: (context) {
                              WalletProvider? walletProvider;
                              try {
                                walletProvider = Provider.of<WalletProvider>(
                                  context,
                                  listen: true,
                                );
                              } on ProviderNotFoundException {
                                walletProvider = null;
                              }
                              final userBalance =
                                  walletProvider?.userBalance ?? 0;
                              final sellerBalance =
                                  walletProvider?.sellerBalance ?? 0;
                              final pendingBalance =
                                  walletProvider?.summary.pendingBalance ?? 0;
                              final isSeller = profile?.isSellerOrAdmin ?? false;

                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const WalletScreen(),
                                      ),
                                    );
                                  },
                                  child: Ink(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFEA543B),
                                          Color(0xFFC2410C),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons
                                                .account_balance_wallet_rounded,
                                            color: Colors.white,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Dompet & Saldo Prelove',
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'User: ${formatRupiah(userBalance)}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              if (isSeller)
                                                Text(
                                                  'Seller: ${formatRupiah(sellerBalance)}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              if (pendingBalance > 0)
                                                Text(
                                                  'Tertahan: ${formatRupiah(pendingBalance)}',
                                                  style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Isi / Kelola',
                                                style: TextStyle(
                                                  color: PreloveColors.primary,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              SizedBox(width: 2),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 16,
                                                color: PreloveColors.primary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),

                          // Pintasan Akun Saya & Dashboard Toko
                          _SectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AKUN SAYA',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: PreloveColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _QuickNavChip(
                                      icon: Icons.person_outline_rounded,
                                      label: 'Pengaturan Profil',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const ProfileSettingsScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    _QuickNavChip(
                                      icon: Icons.location_on_outlined,
                                      label: 'Alamat Pengiriman',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const ShippingAddressScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    _QuickNavChip(
                                      icon: Icons.receipt_long_outlined,
                                      label: 'Pesanan Belanja',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const CheckoutOrderScreen(
                                              initialTabIndex: 1,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    _QuickNavChip(
                                      icon:
                                          Icons.account_balance_wallet_outlined,
                                      label: 'Dompet & Saldo',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const WalletScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    _QuickNavChip(
                                      icon: Icons.favorite_border_rounded,
                                      label: 'Barang Disukai',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const WishlistScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    if (profile?.role == 'admin')
                                      _QuickNavChip(
                                        icon:
                                            Icons.admin_panel_settings_outlined,
                                        label: 'Dasbor Admin',
                                        highlighted: true,
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  const AdminDashboardScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Divider(
                                  color: PreloveColors.border,
                                  height: 1,
                                ),
                                const SizedBox(height: 12),
                                if (profile?.isSellerOrAdmin ?? false) ...[
                                  const Text(
                                    'DASHBOARD TOKO',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: Color(0xFFD97706),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _QuickNavChip(
                                        icon: Icons.storefront_outlined,
                                        label: 'Daftar Barang Toko',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  const SellerCatalogScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                      _QuickNavChip(
                                        icon: Icons.local_shipping_outlined,
                                        label: 'Pesanan Masuk',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  const SellerOrdersScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                      _QuickNavChip(
                                        icon: Icons.verified_user_outlined,
                                        label: 'Verifikasi Seller',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  const SellerVerificationScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  const Text(
                                    'MULAI BERJUALAN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: PreloveColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Akun Anda berstatus User. Ajukan verifikasi seller agar fitur toko dan jual produk aktif setelah disetujui Admin.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: PreloveColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _QuickNavChip(
                                    icon: Icons.verified_user_outlined,
                                    label: 'Ajukan Verifikasi Seller',
                                    highlighted: true,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const SellerVerificationScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Tentang Tim Prelove.id
                          _SectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tentang Tim Prelove.id',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: PreloveColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Prelove.id \u2014 Marketplace Fashion Preloved C2C berbasis Flutter & Supabase.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: PreloveColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                for (final member in _teamMembers)
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 16,
                                          color: PreloveColors.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${member['name']} \u2014 ${member['nim']}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      PreloveColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                member['screens']!,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: PreloveColors
                                                      .textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Keluar dari Akun
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: isSaving ? null : _logout,
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: const Text(
                                'Keluar dari Akun',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: PreloveColors.background,
                                foregroundColor: const Color(0xFFDC2626),
                                side:
                                    const BorderSide(color: Color(0xFFFECACA)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tutup Akun Permanen',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF991B1B),
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Seluruh data akun akan dihapus permanen.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: (isSaving || isUpdatingPassword)
                                      ? null
                                      : _deleteAccount,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFDC2626),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Hapus Akun',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PreloveColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      child: child,
    );
  }
}

class _QuickNavChip extends StatelessWidget {
  const _QuickNavChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(
        icon,
        size: 16,
        color: highlighted ? PreloveColors.primary : PreloveColors.textPrimary,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color:
              highlighted ? PreloveColors.primary : PreloveColors.textPrimary,
        ),
      ),
      backgroundColor:
          highlighted ? PreloveColors.primaryLight : PreloveColors.surfaceSubtle,
      side: BorderSide(
        color: highlighted
            ? PreloveColors.primary.withValues(alpha: 0.35)
            : PreloveColors.border,
      ),
      onPressed: onTap,
    );
  }
}
