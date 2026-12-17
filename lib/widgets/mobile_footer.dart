import 'package:flutter/material.dart';

import '../models/product.dart';

/// Compact mobile footer adapted from the prelove.id web footer.
class MobileFooter extends StatelessWidget {
  const MobileFooter({super.key, required this.onLinkTap});

  final ValueChanged<String> onLinkTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: const BoxDecoration(
        color: PreloveColors.surfaceSubtle,
        border: Border(top: BorderSide(color: PreloveColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'prelove.id',
            style: TextStyle(
              color: PreloveColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Platform marketplace terpercaya untuk jual beli komoditas preloved berkualitas. Temukan barang impianmu atau mulai hasilkan cuan dari barang yang tak lagi terpakai di rumah.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FooterColumn(
                  title: 'JELAJAHI',
                  items: const [
                    'Tentang Kami',
                    'Mulai Jualan',
                    'FAQ (Tanya Jawab)',
                  ],
                  onLinkTap: onLinkTap,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _FooterColumn(
                  title: 'BANTUAN & LEGAL',
                  items: const [
                    'Contact Us',
                    'Privacy Policy',
                    'Terms & Conditions',
                  ],
                  onLinkTap: onLinkTap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: PreloveColors.border, height: 1),
          const SizedBox(height: 14),
          const Text(
            '© 2026 prelove.id. Seluruh hak cipta dilindungi.',
            style: TextStyle(
              fontSize: 11.5,
              color: PreloveColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({
    required this.title,
    required this.items,
    required this.onLinkTap,
  });

  final String title;
  final List<String> items;
  final ValueChanged<String> onLinkTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: PreloveColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: GestureDetector(
              onTap: () => onLinkTap(item),
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: PreloveColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
