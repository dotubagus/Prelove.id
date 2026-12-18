import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/product.dart';
import '../data/wallet_repository.dart';
import '../models/chat_models.dart';

/// Result returned when the user confirms a Top-Up form.
class TopUpSubmission {
  const TopUpSubmission({
    required this.amount,
    required this.paymentMethod,
    this.note,
  });

  final int amount;
  final String paymentMethod;
  final String? note;
}

/// Result returned when the user confirms a Tarik Saldo form.
class WithdrawSubmission {
  const WithdrawSubmission({
    required this.amount,
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
  });

  final int amount;
  final String bankName;
  final String accountNumber;
  final String accountHolder;
}

/// Modal bottom sheet for topping up wallet balance.
class TopUpBottomSheet extends StatefulWidget {
  const TopUpBottomSheet({super.key});

  static Future<TopUpSubmission?> show(BuildContext context) {
    return showModalBottomSheet<TopUpSubmission>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const TopUpBottomSheet(),
    );
  }

  @override
  State<TopUpBottomSheet> createState() => _TopUpBottomSheetState();
}

class _TopUpBottomSheetState extends State<TopUpBottomSheet> {
  static const List<int> _presets = [50000, 100000, 250000, 500000];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Nominal top-up wajib diisi';
    }
    final parsed = int.tryParse(digits) ?? 0;
    if (parsed < WalletRepository.minTransactionAmount) {
      return 'Minimal top-up ${formatRupiah(WalletRepository.minTransactionAmount)}';
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount =
        int.parse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      TopUpSubmission(
        amount: amount,
        paymentMethod: 'Midtrans',
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: SingleChildScrollView(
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
                'Top-Up Saldo Dompet',
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih nominal cepat atau masukkan nominal isi saldo Anda.',
                style: TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((preset) {
                  return ActionChip(
                    backgroundColor: PreloveColors.primaryLight,
                    side: const BorderSide(color: PreloveColors.primary),
                    label: Text(
                      formatRupiah(preset),
                      style: const TextStyle(
                        color: PreloveColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      _amountController.text = preset.toString();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validateAmount,
                decoration: _sheetInputDecoration(
                  label: 'Nominal Top-Up (Rp)',
                  hint: 'Minimal 10000',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                decoration: _sheetInputDecoration(
                  label: 'Catatan (opsional)',
                  hint: 'Mis. Saldo belanja bulanan',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Lanjut ke Pembayaran Midtrans',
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
      ),
    );
  }
}

/// Modal bottom sheet for withdrawing active wallet balance to bank/e-wallet.
class WithdrawBottomSheet extends StatefulWidget {
  const WithdrawBottomSheet({
    super.key,
    required this.activeBalance,
  });

  final int activeBalance;

  static Future<WithdrawSubmission?> show(
    BuildContext context, {
    required int activeBalance,
  }) {
    return showModalBottomSheet<WithdrawSubmission>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => WithdrawBottomSheet(activeBalance: activeBalance),
    );
  }

  @override
  State<WithdrawBottomSheet> createState() => _WithdrawBottomSheetState();
}

class _WithdrawBottomSheetState extends State<WithdrawBottomSheet> {
  static const List<String> _banks = [
    'BCA',
    'BRI',
    'Mandiri',
    'BNI',
    'GoPay',
    'OVO',
    'DANA',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _accountHolderController =
      TextEditingController();

  String _selectedBank = _banks.first;

  @override
  void dispose() {
    _amountController.dispose();
    _accountNumberController.dispose();
    _accountHolderController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Nominal penarikan wajib diisi';
    }
    final parsed = int.tryParse(digits) ?? 0;
    if (parsed < WalletRepository.minTransactionAmount) {
      return 'Minimal penarikan ${formatRupiah(WalletRepository.minTransactionAmount)}';
    }
    if (parsed > widget.activeBalance) {
      return 'Melebihi saldo aktif (${formatRupiah(widget.activeBalance)})';
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount =
        int.parse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), ''));

    Navigator.of(context).pop(
      WithdrawSubmission(
        amount: amount,
        bankName: _selectedBank,
        accountNumber: _accountNumberController.text.trim(),
        accountHolder: _accountHolderController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final canWithdraw =
        widget.activeBalance >= WalletRepository.minTransactionAmount;
    final parsedAmount = int.tryParse(
          _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final netReceived = parsedAmount > WalletRepository.bankWithdrawalFee
        ? parsedAmount - WalletRepository.bankWithdrawalFee
        : 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: SingleChildScrollView(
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
                'Tarik Saldo Dompet',
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Saldo aktif tersedia: ${formatRupiah(widget.activeBalance)}',
                style: const TextStyle(
                  color: PreloveColors.primary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!canWithdraw) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text(
                    'Saldo aktif Anda belum mencapai minimal penarikan (${formatRupiah(WalletRepository.minTransactionAmount)}).',
                    style: const TextStyle(
                      color: Color(0xFF92400E),
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Tujuan Penarikan (Bank / E-Wallet)',
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _banks.map((bank) {
                  final selected = _selectedBank == bank;
                  return ChoiceChip(
                    label: Text(
                      bank,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : PreloveColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: PreloveColors.primary,
                    backgroundColor: PreloveColors.surfaceSubtle,
                    side: BorderSide(
                      color: selected
                          ? PreloveColors.primary
                          : PreloveColors.border,
                    ),
                    onSelected: (_) => setState(() => _selectedBank = bank),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (val) => (val?.trim().length ?? 0) < 5
                    ? 'Nomor rekening / e-wallet minimal 5 digit'
                    : null,
                decoration: _sheetInputDecoration(
                  label: 'Nomor Rekening / E-Wallet',
                  hint: 'Contoh: 1234567890',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accountHolderController,
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Nama pemilik rekening wajib diisi'
                    : null,
                decoration: _sheetInputDecoration(
                  label: 'Nama Pemilik Rekening',
                  hint: 'Contoh: I Kadek Rica Cahyani',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validateAmount,
                onChanged: (_) => setState(() {}),
                decoration: _sheetInputDecoration(
                  label: 'Nominal Penarikan (Rp)',
                  hint: 'Minimal 10000',
                  prefixText: 'Rp ',
                  suffixIcon: canWithdraw
                      ? TextButton(
                          onPressed: () {
                            setState(() {
                              _amountController.text =
                                  widget.activeBalance.toString();
                            });
                          },
                          child: const Text(
                            'Semua',
                            style: TextStyle(
                              color: PreloveColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PreloveColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: PreloveColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Potongan Admin Bank',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                        Text(
                          '-${formatRupiah(WalletRepository.bankWithdrawalFee)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Dana Diterima Bersih',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        Text(
                          formatRupiah(netReceived),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: PreloveColors.negoText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: canWithdraw ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    disabledBackgroundColor:
                        PreloveColors.primary.withValues(alpha: 0.45),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Ajukan Penarikan',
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
      ),
    );
  }
}

InputDecoration _sheetInputDecoration({
  required String label,
  required String hint,
  String? prefixText,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefixText,
    suffixIcon: suffixIcon,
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
  );
}
