import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../models/seller_verification.dart';

/// Kartu status verifikasi seller beserta stepper 3 tahap, manfaat lencana,
/// dan ringkasan pengajuan dengan NIK yang sudah dimasking.
class VerificationStatusCard extends StatelessWidget {
  const VerificationStatusCard({
    super.key,
    required this.status,
    this.profile,
    this.request,
  });

  final SellerVerificationStatus status;
  final SellerVerificationProfile? profile;
  final SellerVerificationRequest? request;

  @override
  Widget build(BuildContext context) {
    final palette = _StatusPalette.fromStatus(status);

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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: palette.accentColor.withValues(alpha: 0.14),
                  child: Icon(
                    palette.icon,
                    size: 20,
                    color: palette.accentColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: palette.accentColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        palette.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: palette.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ThreeStageStepper(status: status),
          if (status == SellerVerificationStatus.rejected &&
              request?.reviewNote != null &&
              request!.reviewNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Catatan Perbaikan: ${request!.reviewNote!.trim()}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF991B1B),
                ),
              ),
            ),
          ],
          if (request != null && status != SellerVerificationStatus.notSubmitted) ...[
            const SizedBox(height: 14),
            const Divider(color: PreloveColors.border, height: 1),
            const SizedBox(height: 12),
            const Text(
              'Ringkasan Pengajuan',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _SummaryRow(label: 'Nama Toko', value: request!.storeName),
            _SummaryRow(label: 'Nama di KTP', value: request!.fullNameOnId),
            _SummaryRow(label: 'NIK (Disamarkan)', value: request!.maskedNik),
            _SummaryRow(label: 'Nomor HP', value: request!.phone),
            _SummaryRow(label: 'Kota', value: request!.city),
            _SummaryRow(label: 'Alamat', value: request!.address),
            _SummaryRow(
              label: 'Waktu Kirim',
              value: request!.formattedSubmittedAt,
            ),
          ],
          const SizedBox(height: 14),
          const Divider(color: PreloveColors.border, height: 1),
          const SizedBox(height: 12),
          const Text(
            'Manfaat Lencana Verified Seller',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: PreloveColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const _BenefitItem(
            text: 'Menampilkan lencana terverifikasi resmi di profil toko Anda.',
          ),
          const SizedBox(height: 4),
          const _BenefitItem(
            text: 'Meningkatkan rasa aman dan kepercayaan calon pembeli preloved.',
          ),
          const SizedBox(height: 4),
          const _BenefitItem(
            text: 'Mempermudah proses transaksi dan penyelesaian pesanan toko.',
          ),
        ],
      ),
    );
  }
}

class _ThreeStageStepper extends StatelessWidget {
  const _ThreeStageStepper({required this.status});

  final SellerVerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final activeStep = switch (status) {
      SellerVerificationStatus.notSubmitted => 0,
      SellerVerificationStatus.rejected => 0,
      SellerVerificationStatus.pending => 1,
      SellerVerificationStatus.verified => 2,
    };

    return Row(
      children: [
        _StepNode(
          number: '1',
          label: 'Isi Data',
          isDone: activeStep > 0,
          isCurrent: activeStep == 0,
        ),
        _StepConnector(isActive: activeStep >= 1),
        _StepNode(
          number: '2',
          label: 'Tinjau',
          isDone: activeStep > 1,
          isCurrent: activeStep == 1,
        ),
        _StepConnector(isActive: activeStep >= 2),
        _StepNode(
          number: '3',
          label: 'Terverifikasi',
          isDone: activeStep == 2,
          isCurrent: activeStep == 2,
        ),
      ],
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.number,
    required this.label,
    required this.isDone,
    required this.isCurrent,
  });

  final String number;
  final String label;
  final bool isDone;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final bgColor = isDone
        ? PreloveColors.negoText
        : (isCurrent ? PreloveColors.primary : PreloveColors.surfaceSubtle);
    final fgColor = (isDone || isCurrent)
        ? Colors.white
        : PreloveColors.textMuted;

    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone
                  ? PreloveColors.negoText
                  : (isCurrent ? PreloveColors.primary : PreloveColors.border),
            ),
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text(
                  number,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: (isDone || isCurrent) ? FontWeight.w700 : FontWeight.w500,
            color: (isDone || isCurrent)
                ? PreloveColors.textPrimary
                : PreloveColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  const _StepConnector({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
        color: isActive ? PreloveColors.primary : PreloveColors.border,
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: PreloveColors.textSecondary,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontSize: 12, color: PreloveColors.textSecondary),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  const _BenefitItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.verified_outlined,
            size: 15,
            color: PreloveColors.negoText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: PreloveColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusPalette {
  const _StatusPalette({
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.description,
  });

  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final String description;

  static _StatusPalette fromStatus(SellerVerificationStatus status) {
    switch (status) {
      case SellerVerificationStatus.pending:
        return const _StatusPalette(
          icon: Icons.hourglass_top_rounded,
          accentColor: Color(0xFFB45309),
          backgroundColor: Color(0xFFFEF3C7),
          borderColor: Color(0xFFFCD34D),
          textColor: Color(0xFF92400E),
          description:
              'Pengajuan verifikasi toko Anda sudah tersimpan dan menunggu peninjauan admin.',
        );
      case SellerVerificationStatus.verified:
        return const _StatusPalette(
          icon: Icons.verified_rounded,
          accentColor: PreloveColors.negoText,
          backgroundColor: PreloveColors.negoBg,
          borderColor: Color(0xFFA7F3D0),
          textColor: PreloveColors.negoText,
          description:
              'Selamat! Akun penjual Anda telah berstatus Terverifikasi secara resmi di database.',
        );
      case SellerVerificationStatus.rejected:
        return const _StatusPalette(
          icon: Icons.report_problem_outlined,
          accentColor: Color(0xFFDC2626),
          backgroundColor: Color(0xFFFEE2E2),
          borderColor: Color(0xFFFCA5A5),
          textColor: Color(0xFF991B1B),
          description:
              'Pengajuan verifikasi memerlukan perbaikan data atau dokumen sebelum diajukan ulang.',
        );
      case SellerVerificationStatus.notSubmitted:
        return const _StatusPalette(
          icon: Icons.verified_user_outlined,
          accentColor: PreloveColors.textPrimary,
          backgroundColor: PreloveColors.surfaceSubtle,
          borderColor: PreloveColors.border,
          textColor: PreloveColors.textSecondary,
          description:
              'Lengkapi data toko dan unggah dokumen identitas untuk memperoleh lencana Verified Seller.',
        );
    }
  }
}
