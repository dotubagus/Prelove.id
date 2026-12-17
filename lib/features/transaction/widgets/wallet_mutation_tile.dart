import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';
import '../models/wallet_models.dart';

/// Card displaying a single incoming or outgoing wallet balance mutation.
class WalletMutationTile extends StatelessWidget {
  const WalletMutationTile({
    super.key,
    required this.mutation,
    this.hideAmount = false,
  });

  final WalletMutation mutation;
  final bool hideAmount;

  @override
  Widget build(BuildContext context) {
    final bool isEscrow =
        mutation.category == WalletMutationCategory.escrowPending;

    final (IconData icon, Color iconBg, Color iconColor, Color amountColor) =
        isEscrow
            ? (
                Icons.schedule_rounded,
                const Color(0xFFFEF3C7),
                const Color(0xFFB45309),
                const Color(0xFFB45309),
              )
            : mutation.isCredit
                ? (
                    Icons.south_west_rounded,
                    PreloveColors.negoBg,
                    PreloveColors.negoText,
                    PreloveColors.negoText,
                  )
                : (
                    Icons.north_east_rounded,
                    const Color(0xFFFEE2E2),
                    const Color(0xFFB91C1C),
                    const Color(0xFFB91C1C),
                  );

    final prefix = mutation.isCredit ? '+' : '-';
    final amountDisplay = hideAmount
        ? '$prefix Rp ••••••'
        : '$prefix${formatRupiah(mutation.amount)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        mutation.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PreloveColors.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      amountDisplay,
                      style: TextStyle(
                        color: amountColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  mutation.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PreloveColors.textSecondary,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        mutation.statusLabel,
                        style: TextStyle(
                          color: iconColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      mutation.referenceCode,
                      style: const TextStyle(
                        color: PreloveColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '• ${_formatDate(mutation.createdAt)}',
                      style: const TextStyle(
                        color: PreloveColors.textMuted,
                        fontSize: 11,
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

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $hh:$mm';
  }
}
