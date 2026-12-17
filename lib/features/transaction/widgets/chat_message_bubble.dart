import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';

/// Displays either a standard chat bubble or a rich negotiation offer card.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.canRespondToOffer,
    required this.isUpdatingOffer,
    this.productPrice,
    this.onAcceptOffer,
    this.onRejectOffer,
  });

  final ChatMessage message;
  final bool isMine;
  final bool canRespondToOffer;
  final bool isUpdatingOffer;
  final int? productPrice;
  final VoidCallback? onAcceptOffer;
  final VoidCallback? onRejectOffer;

  @override
  Widget build(BuildContext context) {
    final alignment =
        isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (message.isOffer)
            _OfferCard(
              message: message,
              isMine: isMine,
              canRespondToOffer: canRespondToOffer,
              isUpdatingOffer: isUpdatingOffer,
              productPrice: productPrice,
              onAcceptOffer: onAcceptOffer,
              onRejectOffer: onRejectOffer,
            )
          else
            _TextBubble(message: message, isMine: isMine),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _formatTime(message.createdAt),
              style: const TextStyle(
                color: PreloveColors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({
    required this.message,
    required this.isMine,
  });

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.76,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? PreloveColors.primary : PreloveColors.surfaceSubtle,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine
              ? null
              : Border.all(color: PreloveColors.border),
        ),
        child: Text(
          message.message,
          style: TextStyle(
            color: isMine ? Colors.white : PreloveColors.textPrimary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.message,
    required this.isMine,
    required this.canRespondToOffer,
    required this.isUpdatingOffer,
    this.productPrice,
    this.onAcceptOffer,
    this.onRejectOffer,
  });

  final ChatMessage message;
  final bool isMine;
  final bool canRespondToOffer;
  final bool isUpdatingOffer;
  final int? productPrice;
  final VoidCallback? onAcceptOffer;
  final VoidCallback? onRejectOffer;

  @override
  Widget build(BuildContext context) {
    final status = message.offerStatus ?? OfferStatus.pending;
    final offerPrice = message.offerPrice ?? 0;

    final int? discountPercent =
        (productPrice != null && productPrice! > 0 && offerPrice < productPrice!)
            ? (((productPrice! - offerPrice) / productPrice!) * 100).round()
            : null;

    final (Color badgeBg, Color badgeText, Color borderColor) = switch (status) {
      OfferStatus.pending => (
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
          const Color(0xFFFDE68A),
        ),
      OfferStatus.accepted => (
          PreloveColors.negoBg,
          PreloveColors.negoText,
          const Color(0xFF6EE7B7),
        ),
      OfferStatus.rejected => (
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
          const Color(0xFFFECACA),
        ),
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.84,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PreloveColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_offer_rounded,
                  size: 16,
                  color: PreloveColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isMine ? 'Tawaran Nego Anda' : 'Tawaran Nego Masuk',
                    style: const TextStyle(
                      color: PreloveColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    status.label,
                    style: TextStyle(
                      color: badgeText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatRupiah(offerPrice),
                  style: const TextStyle(
                    color: PreloveColors.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (discountPercent != null && discountPercent > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '(-$discountPercent%)',
                    style: const TextStyle(
                      color: PreloveColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
            if (message.message.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message.message,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
            if (canRespondToOffer) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: OutlinedButton(
                        onPressed: isUpdatingOffer ? null : onRejectOffer,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB91C1C),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Tolak',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 38,
                      child: ElevatedButton.icon(
                        onPressed: isUpdatingOffer ? null : onAcceptOffer,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PreloveColors.negoText,
                          disabledBackgroundColor:
                              PreloveColors.negoText.withValues(alpha: 0.6),
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: isUpdatingOffer
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                              ),
                        label: Text(
                          isUpdatingOffer ? 'Menyimpan...' : 'Setujui Tawaran',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (status == OfferStatus.pending) ...[
              const SizedBox(height: 8),
              const Text(
                'Menunggu konfirmasi lawan transaksi...',
                style: TextStyle(
                  color: PreloveColors.textMuted,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ] else if (status == OfferStatus.accepted) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: PreloveColors.negoBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: PreloveColors.negoText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Tawaran disetujui pada harga ${formatRupiah(offerPrice)}.',
                        style: const TextStyle(
                          color: PreloveColors.negoText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (status == OfferStatus.rejected) ...[
              const SizedBox(height: 8),
              const Text(
                'Tawaran ditolak. Anda dapat mengajukan tawaran baru.',
                style: TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
