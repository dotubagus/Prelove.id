import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/product.dart';

/// Data gambar dokumen verifikasi yang dipilih melalui [ImagePicker].
class PickedVerificationImage {
  const PickedVerificationImage({
    required this.bytes,
    required this.fileName,
    required this.path,
  });

  final Uint8List bytes;
  final String fileName;
  final String path;
}

/// Kartu unggah dokumen verifikasi (Foto KTP / Foto Selfie + KTP)
/// menggunakan `XFile` + `Uint8List` + `Image.memory` tanpa `dart:io`.
class VerificationDocPicker extends StatelessWidget {
  const VerificationDocPicker({
    super.key,
    required this.title,
    required this.subtitle,
    required this.bytes,
    required this.isDisabled,
    required this.picker,
    required this.onPicked,
    required this.onClear,
    required this.onPickError,
    this.fallbackPathHint,
  });

  final String title;
  final String subtitle;
  final Uint8List? bytes;
  final bool isDisabled;
  final ImagePicker picker;
  final ValueChanged<PickedVerificationImage> onPicked;
  final VoidCallback onClear;
  final ValueChanged<String> onPickError;
  final String? fallbackPathHint;

  Future<void> _showSourceSheet(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Sumber $title',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: PreloveColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                if (kIsWeb)
                  const Text(
                    'Pada browser Web, kamera bergantung pada perangkat; galeri akan membuka pemilih file.',
                    style: TextStyle(
                      fontSize: 12,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 10),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: PreloveColors.primaryLight,
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: PreloveColors.primary,
                    ),
                  ),
                  title: const Text(
                    'Kamera',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Ambil foto langsung dari kamera'),
                  onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: PreloveColors.primaryLight,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: PreloveColors.primary,
                    ),
                  ),
                  title: const Text(
                    'Galeri',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Pilih foto dari penyimpanan perangkat'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !context.mounted) return;
    await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
      );
      if (picked == null) return;

      final imageBytes = await picked.readAsBytes();
      if (imageBytes.isEmpty) {
        onPickError('File foto kosong. Silakan pilih foto lain.');
        return;
      }

      final fileName = picked.name.isNotEmpty
          ? picked.name
          : 'doc_${DateTime.now().millisecondsSinceEpoch}.jpg';

      onPicked(
        PickedVerificationImage(
          bytes: imageBytes,
          fileName: fileName,
          path: picked.path,
        ),
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('camera_access_denied') ||
          code.contains('photo_access_denied') ||
          code.contains('permission')) {
        onPickError(
          'Izin kamera/galeri ditolak. Aktifkan izin di pengaturan perangkat Anda.',
        );
      } else {
        onPickError(
          'Gagal mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}: ${e.message ?? e.code}',
        );
      }
    } catch (_) {
      onPickError('Tidak dapat mengambil gambar. Coba pilih melalui galeri.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = bytes != null && bytes!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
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
                        fontSize: 11.5,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasImage)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: PreloveColors.negoBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Siap',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.negoText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: isDisabled ? null : () => _showSourceSheet(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: PreloveColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PreloveColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: hasImage
                  ? Image.memory(
                      bytes!,
                      fit: BoxFit.cover,
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.badge_outlined,
                          size: 32,
                          color: PreloveColors.textMuted,
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            fallbackPathHint != null &&
                                    fallbackPathHint!.trim().isNotEmpty
                                ? 'Foto sebelumnya tidak ditemukan. Ketuk untuk unggah ulang.'
                                : 'Ketuk untuk pilih $title (Kamera / Galeri)',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: isDisabled ? null : () => _showSourceSheet(context),
                style: TextButton.styleFrom(
                  foregroundColor: PreloveColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                label: Text(
                  hasImage ? 'Ganti Foto' : 'Pilih Foto',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hasImage) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: isDisabled ? null : onClear,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
