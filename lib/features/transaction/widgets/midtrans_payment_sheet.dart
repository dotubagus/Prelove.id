import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/product.dart';
import '../data/midtrans_payment_service.dart';
import '../models/chat_models.dart';

/// Interactive 2-step Midtrans Snap + Payment Simulator bottom sheet
/// used by both Checkout (T09) and Dompet Top-Up (T13).
class MidtransPaymentSheet extends StatefulWidget {
  const MidtransPaymentSheet({
    super.key,
    required this.title,
    required this.orderId,
    required this.amount,
    this.initialChannel = MidtransChannel.qris,
    this.service,
  });

  final String title;
  final String orderId;
  final int amount;
  final MidtransChannel initialChannel;
  final MidtransPaymentService? service;

  static Future<MidtransPaymentResult?> show(
    BuildContext context, {
    required String title,
    required String orderId,
    required int amount,
    MidtransChannel initialChannel = MidtransChannel.qris,
    MidtransPaymentService? service,
  }) {
    return showModalBottomSheet<MidtransPaymentResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MidtransPaymentSheet(
        title: title,
        orderId: orderId,
        amount: amount,
        initialChannel: initialChannel,
        service: service,
      ),
    );
  }

  @override
  State<MidtransPaymentSheet> createState() => _MidtransPaymentSheetState();
}

class _MidtransPaymentSheetState extends State<MidtransPaymentSheet> {
  late MidtransChannel _selectedChannel;
  late final MidtransPaymentService _service;

  bool _isCreatingInvoice = false;
  bool _awaitingSimulation = false;
  bool _isVerifyingPayment = false;
  bool _isSandboxLive = false;
  String? _snapToken;
  String? _redirectUrl;
  String? _livePaymentCode;
  String? _billerCode;
  String? _chargeError;

  @override
  void initState() {
    super.initState();
    _selectedChannel = widget.initialChannel;
    _service = widget.service ?? MidtransPaymentService();
  }

  String _virtualAccountNumber(MidtransChannel channel) {
    final suffix = widget.orderId.hashCode.abs().toString().padLeft(8, '0');
    final tail = suffix.substring(0, 8);
    switch (channel) {
      case MidtransChannel.bcaVa:
        return '88010$tail';
      case MidtransChannel.briVa:
        return '88810$tail';
      case MidtransChannel.mandiriBill:
        return '70012$tail';
      case MidtransChannel.bniVa:
        return '88080$tail';
      case MidtransChannel.qris:
        return 'QRIS-MIDTRANS-$tail';
    }
  }

  Future<void> _createPendingTransaction() async {
    if (_isCreatingInvoice) return;
    setState(() {
      _isCreatingInvoice = true;
      _chargeError = null;
    });

    final snap = await _service.requestSnapTransaction(
      orderId: widget.orderId,
      grossAmount: widget.amount,
      customerName: 'Pelanggan Prelove.id',
      customerEmail: 'customer@prelove.id',
    );

    final charge = await _service.createSandboxCharge(
      orderId: widget.orderId,
      grossAmount: widget.amount,
      channel: _selectedChannel,
    );

    if (!mounted) return;
    setState(() {
      _snapToken = snap.token;
      _redirectUrl = snap.redirectUrl;
      _livePaymentCode = charge.paymentCode;
      _billerCode = charge.billerCode;
      _isSandboxLive = charge.isSandboxLive;
      _chargeError = charge.errorMessage;
      _isCreatingInvoice = false;
      _awaitingSimulation = true;
    });
  }

  Future<void> _checkLiveStatus() async {
    if (_isVerifyingPayment) return;
    setState(() => _isVerifyingPayment = true);

    final status =
        await _service.checkSandboxTransactionStatus(widget.orderId);
    if (!mounted) return;

    if (status == 'settlement' || status == 'capture') {
      Navigator.of(context).pop(
        MidtransPaymentResult(
          orderId: widget.orderId,
          amount: widget.amount,
          channel: _selectedChannel,
          transactionStatus: status!,
          snapToken: _snapToken,
          redirectUrl: _redirectUrl,
        ),
      );
      return;
    }

    setState(() => _isVerifyingPayment = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == null
              ? 'Gagal memeriksa status transaksi di Midtrans.'
              : 'Status di Midtrans masih "${status.toUpperCase()}". Selesaikan pembayaran di simulator.sandbox.midtrans.com lalu cek lagi.',
        ),
      ),
    );
  }

  Future<void> _simulatePaymentSuccess() async {
    if (_isVerifyingPayment) return;
    setState(() => _isVerifyingPayment = true);

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    Navigator.of(context).pop(
      MidtransPaymentResult(
        orderId: widget.orderId,
        amount: widget.amount,
        channel: _selectedChannel,
        transactionStatus: 'settlement',
        snapToken: _snapToken,
        redirectUrl: _redirectUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final paymentCode =
        _livePaymentCode ?? _virtualAccountNumber(_selectedChannel);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: SingleChildScrollView(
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'MIDTRANS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: PreloveColors.textPrimary,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: (_isCreatingInvoice || _isVerifyingPayment)
                      ? null
                      : () => Navigator.of(context).pop(null),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: PreloveColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: PreloveColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Tagihan',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: PreloveColors.textSecondary,
                        ),
                      ),
                      Text(
                        widget.orderId,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: PreloveColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatRupiah(widget.amount),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: PreloveColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _service.isConfigured
                        ? 'Client Key aktif: ${_service.maskedClientKey}'
                        : 'Mode Simulator Sandbox Midtrans',
                    style: const TextStyle(
                      fontSize: 11,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!_awaitingSimulation) ...[
              const Text(
                '1. Pilih Metode Pembayaran Midtrans',
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final channel in MidtransChannel.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: _isCreatingInvoice
                        ? null
                        : () => setState(() => _selectedChannel = channel),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedChannel == channel
                            ? PreloveColors.primaryLight
                            : PreloveColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedChannel == channel
                              ? PreloveColors.primary
                              : PreloveColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedChannel == channel
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 20,
                            color: _selectedChannel == channel
                                ? PreloveColors.primary
                                : PreloveColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  channel.label,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: PreloveColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  channel.subtitle,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: PreloveColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed:
                      _isCreatingInvoice ? null : _createPendingTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isCreatingInvoice
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Buat Tagihan Midtrans',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'MENUNGGU PEMBAYARAN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _selectedChannel.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedChannel == MidtransChannel.qris
                          ? 'Kode Bayar QRIS'
                          : 'Nomor Virtual Account',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: PreloveColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.qr_code_2_rounded,
                          size: 28,
                          color: PreloveColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SelectableText(
                            paymentCode,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: PreloveColors.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: paymentCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Kode pembayaran disalin.'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          label: const Text('Salin'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_billerCode != null) ...[
                      Text(
                        'Kode Perusahaan (Biller Code): $_billerCode',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: PreloveColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (_chargeError != null) ...[
                      Text(
                        'Catatan Midtrans API: $_chargeError (dialihkan ke simulasi lokal).',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFB91C1C),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      _isSandboxLive
                          ? 'Kode ini terdaftar aktif di Midtrans Sandbox. Masukkan kode di simulator.sandbox.midtrans.com lalu tekan "Cek Status di Midtrans".'
                          : 'Mode Simulasi Lokal: MIDTRANS_SERVER_KEY belum diisi di --dart-define, sehingga kode ini tidak terdaftar di web simulator.sandbox.midtrans.com. Gunakan tombol simulasi di bawah.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF92400E),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_isSandboxLive) ...[
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isVerifyingPayment ? null : _checkLiveStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isVerifyingPayment
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sync_rounded, size: 18),
                    label: Text(
                      _isVerifyingPayment
                          ? 'Mengecek Status Midtrans...'
                          : 'Cek Status di Midtrans',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed:
                      _isVerifyingPayment ? null : _simulatePaymentSuccess,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.negoText,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _isVerifyingPayment
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.verified_rounded, size: 18),
                  label: Text(
                    _isVerifyingPayment
                        ? 'Memverifikasi Pembayaran...'
                        : 'Bayar Sekarang (Simulasi Midtrans)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isVerifyingPayment
                          ? null
                          : () => setState(() => _awaitingSimulation = false),
                      child: const Text('Ganti Metode'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextButton(
                      onPressed: _isVerifyingPayment
                          ? null
                          : () => Navigator.of(context).pop(null),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                      ),
                      child: const Text('Batalkan Transaksi'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
