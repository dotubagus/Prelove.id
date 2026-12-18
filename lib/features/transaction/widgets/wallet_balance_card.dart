import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';

/// Hero balance card displaying active balance, pending escrow, Top-Up &
/// Tarik Saldo action buttons, plus incoming/outgoing totals strip.
class WalletBalanceCard extends StatelessWidget {
  const WalletBalanceCard({
    super.key,
    required this.scopeLabel,
    required this.activeBalance,
    required this.pendingBalance,
    required this.totalCredit,
    required this.totalDebit,
    required this.hideBalance,
    required this.isBusy,
    required this.onToggleHideBalance,
    this.onTapTopUp,
    required this.onTapWithdraw,
  });

  final String scopeLabel;
  final int activeBalance;
  final int pendingBalance;
  final int totalCredit;
  final int totalDebit;
  final bool hideBalance;
  final bool isBusy;
  final VoidCallback onToggleHideBalance;
  final VoidCallback? onTapTopUp;
  final VoidCallback onTapWithdraw;

  @override
  Widget build(BuildContext context) {
    final balanceText =
        hideBalance ? 'Rp ••••••••' : formatRupiah(activeBalance);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [PreloveColors.primary, Color(0xFFD93F27)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: PreloveColors.primary.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      scopeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFFE4DF),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onToggleHideBalance,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    tooltip: hideBalance
                        ? 'Tampilkan saldo'
                        : 'Sembunyikan saldo',
                    icon: Icon(
                      hideBalance
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                balanceText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              if (pendingBalance > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Dana Tertahan (Escrow): ${hideBalance ? 'Rp ••••••' : formatRupiah(pendingBalance)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (onTapTopUp != null) ...[
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: isBusy ? null : onTapTopUp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: PreloveColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Top-Up',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : onTapWithdraw,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                            color: Colors.white,
                            width: 1.3,
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 18,
                        ),
                        label: const Text(
                          'Tarik Saldo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FlowMetricTile(
                label: 'Total Masuk',
                amountText: hideBalance
                    ? 'Rp ••••••'
                    : formatRupiah(totalCredit),
                icon: Icons.south_west_rounded,
                iconColor: PreloveColors.negoText,
                iconBg: PreloveColors.negoBg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FlowMetricTile(
                label: 'Total Keluar',
                amountText: hideBalance
                    ? 'Rp ••••••'
                    : formatRupiah(totalDebit),
                icon: Icons.north_east_rounded,
                iconColor: const Color(0xFFB91C1C),
                iconBg: const Color(0xFFFEE2E2),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FlowMetricTile extends StatelessWidget {
  const _FlowMetricTile({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amountText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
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
