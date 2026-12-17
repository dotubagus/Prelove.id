import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/product_draft.dart';

/// Panel daftar draft produk offline pada Screen 11.
class SellerDraftSection extends StatelessWidget {
  const SellerDraftSection({
    super.key,
    required this.drafts,
    required this.isLoading,
    required this.isSubmittingForm,
    required this.isProcessingDraft,
    required this.onRefresh,
    required this.onRetryDraft,
    required this.onDeleteDraft,
    this.onLoadDraftToForm,
  });

  final List<ProductDraft> drafts;
  final bool isLoading;
  final bool isSubmittingForm;
  final bool Function(int? draftId) isProcessingDraft;
  final VoidCallback onRefresh;
  final ValueChanged<ProductDraft> onRetryDraft;
  final ValueChanged<ProductDraft> onDeleteDraft;
  final ValueChanged<ProductDraft>? onLoadDraftToForm;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 18,
                color: PreloveColors.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Draft Tersimpan (Offline)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: PreloveColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: PreloveColors.primaryLight,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${drafts.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: PreloveColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: isLoading ? null : onRefresh,
                tooltip: 'Muat ulang draft',
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 19,
                  color: PreloveColors.textSecondary,
                ),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          if (kIsWeb) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Text(
                'Catatan Web: Draft disimpan di memori sesi browser aktif. '
                'Penyimpanan SQLite permanen aktif di perangkat Android/mobile.',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: Color(0xFF92400E),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (isLoading && drafts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: PreloveColors.primary,
                ),
              ),
            )
          else if (drafts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
              decoration: BoxDecoration(
                color: PreloveColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 32,
                    color: PreloveColors.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada draft produk offline',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Jika unggahan gagal karena koneksi terputus, data produk otomatis tersimpan di sini untuk dikirim ulang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: drafts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final draft = drafts[index];
                final processing = isProcessingDraft(draft.id);
                final disableActions = processing || isSubmittingForm;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: PreloveColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: PreloveColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              draft.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: PreloveColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Draft',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        draft.formattedPrice,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: PreloveColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _DraftChip(label: draft.category),
                          _DraftChip(label: draft.condition),
                          _DraftChip(label: draft.city),
                          _DraftChip(
                            label: draft.hasLocalImage
                                ? 'Foto siap diunggah'
                                : 'Tanpa foto',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Disimpan: ${_formatDateTime(draft.createdAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: PreloveColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed:
                                disableActions ? null : () => onRetryDraft(draft),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PreloveColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: processing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload_outlined, size: 16),
                            label: Text(
                              processing ? 'Mengirim...' : 'Kirim Ulang',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (onLoadDraftToForm != null)
                            OutlinedButton.icon(
                              onPressed: disableActions
                                  ? null
                                  : () => onLoadDraftToForm!(draft),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PreloveColors.textPrimary,
                                side: const BorderSide(color: PreloveColors.border),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text(
                                'Muat ke Form',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          TextButton.icon(
                            onPressed:
                                disableActions ? null : () => onDeleteDraft(draft),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded, size: 16),
                            label: const Text(
                              'Hapus Draft',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}

class _DraftChip extends StatelessWidget {
  const _DraftChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: PreloveColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: PreloveColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: PreloveColors.textSecondary,
        ),
      ),
    );
  }
}
