import 'package:flutter/material.dart';

import '../models/product.dart';

/// Hero banner adapted from the web landing section ("Jual-Beli baju preloved").
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.onStartSellingTap,
    required this.onHowItWorksTap,
  });

  final VoidCallback onStartSellingTap;
  final VoidCallback onHowItWorksTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      constraints: const BoxConstraints(minHeight: 184),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1F242D),
            Color(0xFF2D333F),
            Color(0xFF42302B),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -28,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PreloveColors.primary.withValues(alpha: 0.22),
              ),
            ),
          ),
          Positioned(
            right: 22,
            bottom: -36,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 20,
            top: 24,
            child: Icon(
              Icons.checkroom_rounded,
              size: 86,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jual-Beli\nbaju preloved',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: onStartSellingTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: PreloveColors.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Mulai berjualan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: onHowItWorksTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Cara kerjanya',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
    );
  }
}

/// Modal panduan cara kerja jual-beli di Prelove.id untuk pembeli dan penjual.
class HowItWorksSheet extends StatelessWidget {
  const HowItWorksSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const HowItWorksSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: PreloveColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cara Kerja Prelove.id',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: PreloveColors.border),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: const [
                  _GuideSectionTitle(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Untuk Pembeli',
                  ),
                  SizedBox(height: 10),
                  _GuideStepTile(
                    step: '1',
                    title: 'Cari & Saring Barang',
                    subtitle:
                        'Jelajahi katalog atau filter berdasarkan kategori, kondisi, dan rentang harga.',
                  ),
                  _GuideStepTile(
                    step: '2',
                    title: 'Chat & Nego Harga',
                    subtitle:
                        'Ajukan tawaran harga langsung ke penjual. Jika disetujui, harga nego otomatis berlaku untuk akun Anda.',
                  ),
                  _GuideStepTile(
                    step: '3',
                    title: 'Checkout Aman',
                    subtitle:
                        'Pilih kurir & ongkir otomatis, lalu bayar melalui Midtrans atau saldo Dompet User (PrelovePay).',
                  ),
                  _GuideStepTile(
                    step: '4',
                    title: 'Terima Barang & Beri Ulasan',
                    subtitle:
                        'Konfirmasi pesanan diterima agar dana diteruskan ke penjual, lalu beri rating & ulasan.',
                  ),
                  SizedBox(height: 18),
                  _GuideSectionTitle(
                    icon: Icons.storefront_outlined,
                    title: 'Untuk Penjual',
                  ),
                  SizedBox(height: 10),
                  _GuideStepTile(
                    step: '1',
                    title: 'Ajukan Verifikasi Seller',
                    subtitle:
                        'Isi nama toko, NIK/NPWP, dan foto KTP untuk membuka akses Toko Saya setelah disetujui Admin.',
                  ),
                  _GuideStepTile(
                    step: '2',
                    title: 'Upload Barang Preloved',
                    subtitle:
                        'Ambil foto barang dengan kamera, atur kondisi & opsi nego (tersimpan ke draft lokal jika offline).',
                  ),
                  _GuideStepTile(
                    step: '3',
                    title: 'Kemas & Input Nomor Resi',
                    subtitle:
                        'Proses pesanan masuk di Toko Saya lalu masukkan nomor resi pengiriman.',
                  ),
                  _GuideStepTile(
                    step: '4',
                    title: 'Tarik Dana Penjualan',
                    subtitle:
                        'Saat pesanan selesai, dana otomatis masuk ke Dompet Seller dan bisa ditarik ke rekening bank.',
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PreloveColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Mengerti',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GuideSectionTitle extends StatelessWidget {
  const _GuideSectionTitle({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: PreloveColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: PreloveColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _GuideStepTile extends StatelessWidget {
  const _GuideStepTile({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final String step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: PreloveColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              step,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: PreloveColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: PreloveColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: PreloveColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
