import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';

/// Result returned from [OfferInputSheet] when the user submits a price offer.
class OfferSubmission {
  const OfferSubmission({
    required this.offerPrice,
    this.note,
  });

  final int offerPrice;
  final String? note;
}

/// Modal bottom sheet for submitting a price negotiation offer.
class OfferInputSheet extends StatefulWidget {
  const OfferInputSheet({
    super.key,
    this.product,
  });

  final ChatProductSummary? product;

  static Future<OfferSubmission?> show(
    BuildContext context, {
    ChatProductSummary? product,
  }) {
    return showModalBottomSheet<OfferSubmission>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => OfferInputSheet(product: product),
    );
  }

  @override
  State<OfferInputSheet> createState() => _OfferInputSheetState();
}

class _OfferInputSheetState extends State<OfferInputSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _priceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<(String label, int price)> _buildQuickOffers() {
    final originalPrice = widget.product?.price ?? 0;
    if (originalPrice <= 0) return const [];

    int roundDown(double raw) {
      if (raw >= 100000) return (raw / 5000).floor() * 5000;
      if (raw >= 10000) return (raw / 1000).floor() * 1000;
      return raw.floor();
    }

    final options = <(String, int)>[
      ('-5%', roundDown(originalPrice * 0.95)),
      ('-10%', roundDown(originalPrice * 0.90)),
      ('-15%', roundDown(originalPrice * 0.85)),
    ];

    return options
        .where((item) => item.$2 > 0 && item.$2 < originalPrice)
        .toList();
  }

  String? _validatePrice(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Nominal tawaran wajib diisi';
    }
    final parsed = int.tryParse(digits);
    if (parsed == null || parsed <= 0) {
      return 'Masukkan nominal harga yang valid';
    }
    final originalPrice = widget.product?.price;
    if (originalPrice != null && originalPrice > 0 && parsed >= originalPrice) {
      return 'Tawaran harus lebih rendah dari harga asli (${formatRupiah(originalPrice)})';
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final digits = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.parse(digits);
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      OfferSubmission(
        offerPrice: parsed,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final quickOffers = _buildQuickOffers();
    final product = widget.product;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: PreloveColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Ajukan Tawaran Nego',
              style: TextStyle(
                color: PreloveColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (product != null) ...[
              const SizedBox(height: 4),
              Text(
                '${product.title} • Harga asli ${formatRupiah(product.price)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
            if (quickOffers.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Pilihan cepat:',
                style: TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: quickOffers.map((item) {
                  return ActionChip(
                    backgroundColor: PreloveColors.primaryLight,
                    side: const BorderSide(color: PreloveColors.primary),
                    label: Text(
                      '${formatRupiah(item.$2)} (${item.$1})',
                      style: const TextStyle(
                        color: PreloveColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      _priceController.text = item.$2.toString();
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _validatePrice,
              decoration: InputDecoration(
                labelText: 'Nominal Tawaran (Rp)',
                hintText: 'Contoh: 450000',
                prefixText: 'Rp ',
                filled: true,
                fillColor: PreloveColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: PreloveColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: PreloveColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: PreloveColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Catatan tambahan (opsional)',
                hintText: 'Mis. Bisa COD area Buleleng atau kirim hari ini?',
                filled: true,
                fillColor: PreloveColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: PreloveColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: PreloveColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: PreloveColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text(
                  'Kirim Tawaran Nego',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
