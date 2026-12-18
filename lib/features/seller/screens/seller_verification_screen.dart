import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/seller_verification.dart';
import '../providers/seller_verification_provider.dart';
import '../repositories/seller_verification_repository.dart';
import '../widgets/verification_doc_picker.dart';
import '../widgets/verification_status_card.dart';

/// Screen 14: Verifikasi Seller (KYC Toko + Sinkron Status `is_verified` Supabase).
/// Mengikuti arsitektur satu arah: Screen -> Provider -> Repository.
class SellerVerificationScreen extends StatelessWidget {
  const SellerVerificationScreen({
    super.key,
    this.provider,
    this.repository,
    this.imagePicker,
  });

  final SellerVerificationProvider? provider;
  final SellerVerificationRepository? repository;
  final ImagePicker? imagePicker;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<SellerVerificationProvider>.value(
        value: provider!,
        child: _SellerVerificationView(imagePicker: imagePicker),
      );
    }

    SellerVerificationProvider? existingProvider;
    try {
      existingProvider =
          Provider.of<SellerVerificationProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return _SellerVerificationView(imagePicker: imagePicker);
    }

    return ChangeNotifierProvider<SellerVerificationProvider>(
      create: (_) => SellerVerificationProvider(
        repository: repository ?? SupabaseSellerVerificationRepository(),
      )..loadData(),
      child: _SellerVerificationView(imagePicker: imagePicker),
    );
  }
}

class _SellerVerificationView extends StatefulWidget {
  const _SellerVerificationView({this.imagePicker});

  final ImagePicker? imagePicker;

  @override
  State<_SellerVerificationView> createState() =>
      _SellerVerificationViewState();
}

class _SellerVerificationViewState extends State<_SellerVerificationView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _nikController = TextEditingController();
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  late final ImagePicker _picker;
  bool _acceptedTerms = false;
  bool _hasPrefilledFromData = false;

  @override
  void initState() {
    super.initState();
    _picker = widget.imagePicker ?? ImagePicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<SellerVerificationProvider>();
      if (!provider.isLoading) {
        provider.loadData();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.watch<SellerVerificationProvider>();
    if (!_hasPrefilledFromData && provider.profile != null) {
      _prefillForm(provider);
      _hasPrefilledFromData = true;
    }
  }

  void _prefillForm(SellerVerificationProvider provider) {
    final profile = provider.profile;
    final request = provider.request;

    if (request != null) {
      _fullNameController.text = request.fullNameOnId;
      _storeNameController.text = request.storeName;
      _phoneController.text = request.phone;
      _cityController.text = request.city;
      _addressController.text = request.address;
      return;
    }

    if (profile != null) {
      _fullNameController.text = profile.fullName;
      _phoneController.text = _digitsOnly(profile.phone ?? '');
      _cityController.text = profile.city ?? '';
      _addressController.text = profile.address ?? '';
    }
  }

  String _digitsOnly(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  @override
  void dispose() {
    _fullNameController.dispose();
    _nikController.dispose();
    _storeNameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _refreshData(SellerVerificationProvider provider) async {
    await provider.loadData();
    if (!mounted) return;
    if (provider.profile != null &&
        provider.effectiveStatus == SellerVerificationStatus.notSubmitted) {
      _prefillForm(provider);
    }
  }

  Future<void> _handleSubmit(SellerVerificationProvider provider) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();

    final success = await provider.submitRequest(
      fullNameOnId: _fullNameController.text,
      nik: _nikController.text,
      storeName: _storeNameController.text,
      phone: _phoneController.text,
      city: _cityController.text,
      address: _addressController.text,
      acceptedTerms: _acceptedTerms,
    );

    if (!mounted) return;

    if (success) {
      _nikController.clear();
      _showSnackBar(
        provider.successMessage ?? 'Pengajuan verifikasi berhasil dikirim.',
      );
    } else if (provider.actionErrorMessage != null) {
      _showSnackBar(provider.actionErrorMessage!, isError: true);
    }
  }

  Future<void> _handleCancel(SellerVerificationProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Batalkan Pengajuan?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        content: const Text(
          'Data pengajuan verifikasi yang tersimpan secara lokal akan dihapus. Anda dapat mengajukan kembali kapan saja.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: PreloveColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final success = await provider.cancelRequest();
    if (!mounted) return;

    if (success) {
      _acceptedTerms = false;
      _nikController.clear();
      _prefillForm(provider);
      _showSnackBar(
        provider.successMessage ?? 'Pengajuan verifikasi dibatalkan.',
      );
    } else if (provider.actionErrorMessage != null) {
      _showSnackBar(provider.actionErrorMessage!, isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFDC2626) : null,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SellerVerificationProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: PreloveColors.surfaceSubtle,
          appBar: AppBar(
            backgroundColor: PreloveColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              'Verifikasi Seller',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed:
                    provider.isLoading ? null : () => _refreshData(provider),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: PreloveColors.textPrimary,
                ),
              ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(color: PreloveColors.border, height: 1),
            ),
          ),
          body: SafeArea(
            child: _buildBody(provider),
          ),
        );
      },
    );
  }

  Widget _buildBody(SellerVerificationProvider provider) {
    if (provider.isLoading && provider.profile == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Memeriksa status verifikasi toko...',
                style: TextStyle(
                  fontSize: 13.5,
                  color: PreloveColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.errorMessage != null && provider.profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                provider.isAuthRequired
                    ? Icons.lock_outline_rounded
                    : Icons.error_outline_rounded,
                size: 48,
                color: provider.isAuthRequired
                    ? PreloveColors.primary
                    : const Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              Text(
                provider.isAuthRequired
                    ? 'Masuk Diperlukan'
                    : 'Gagal Memuat Verifikasi',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PreloveColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: PreloveColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _refreshData(provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final status = provider.effectiveStatus;
    final showForm = status == SellerVerificationStatus.notSubmitted ||
        status == SellerVerificationStatus.rejected ||
        provider.isEditingResubmit;

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => _refreshData(provider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const _DemoPrivacyNoticeBanner(),
          if (kIsWeb) ...[
            const SizedBox(height: 10),
            const _WebSessionNoteBanner(),
          ],
          const SizedBox(height: 12),
          VerificationStatusCard(
            status: status,
            profile: provider.profile,
            request: provider.request,
          ),
          const SizedBox(height: 14),
          if (status == SellerVerificationStatus.verified)
            _buildVerifiedDetails(provider.profile!)
          else if (showForm)
            _buildVerificationForm(provider, status)
          else
            _buildPendingActions(provider),
        ],
      ),
    );
  }

  Widget _buildVerifiedDetails(SellerVerificationProfile profile) {
    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: PreloveColors.negoBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: PreloveColors.negoText,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Verified Seller',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: PreloveColors.negoText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Akun Anda telah terverifikasi secara resmi pada tabel profiles (is_verified = true).',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _ProfileLine(label: 'Nama Pemilik', value: profile.fullName),
          _ProfileLine(label: 'Peran Akun', value: profile.role),
          _ProfileLine(
            label: 'Kota',
            value: (profile.city != null && profile.city!.isNotEmpty)
                ? profile.city!
                : '-',
          ),
          _ProfileLine(
            label: 'Nomor HP',
            value: (profile.phone != null && profile.phone!.isNotEmpty)
                ? profile.phone!
                : '-',
          ),
        ],
      ),
    );
  }

  Widget _buildPendingActions(SellerVerificationProvider provider) {
    final isSubmitting = provider.isSubmitting;
    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Pengajuan Tersimpan di Perangkat',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: PreloveColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Dokumen pengajuan disimpan secara lokal dan tidak diunggah ke bucket publik product-images demi melindungi privasi KTP Anda. Status resmi akan berubah ke Terverifikasi setelah admin menyetujui is_verified pada database.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: isSubmitting
                ? null
                : () {
                    _prefillForm(provider);
                    provider.enterEditMode();
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: PreloveColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text(
              'Ubah / Ajukan Ulang',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: isSubmitting ? null : () => _handleCancel(provider),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.cancel_outlined, size: 18),
            label: const Text(
              'Batalkan Pengajuan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationForm(
    SellerVerificationProvider provider,
    SellerVerificationStatus status,
  ) {
    final isSubmitting = provider.isSubmitting;

    return Container(
      decoration: BoxDecoration(
        color: PreloveColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PreloveColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Syarat Pengajuan Verifikasi',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const _RequirementCheck(text: 'Nama toko & identitas sesuai KTP'),
            const _RequirementCheck(text: 'NIK terdiri dari 16 digit angka valid'),
            const _RequirementCheck(
              text: 'Foto KTP & Foto Selfie + KTP terlihat jelas',
            ),
            const SizedBox(height: 14),
            const Divider(color: PreloveColors.border, height: 1),
            const SizedBox(height: 14),
            _buildLabel('Nama Lengkap Sesuai KTP *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _fullNameController,
              enabled: !isSubmitting,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(hintText: 'Contoh: Budi Santoso'),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.length < 3) {
                  return 'Nama sesuai KTP minimal 3 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildLabel('NIK KTP / NPWP (15-16 Digit Angka) *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nikController,
              enabled: !isSubmitting,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: _inputDecoration(
                hintText: 'Contoh dummy: 5108000000000001',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (!RegExp(r'^\d{15,16}$').hasMatch(trimmed)) {
                  return 'NIK / NPWP wajib 15-16 digit angka.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildLabel('Nama Toko *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _storeNameController,
              enabled: !isSubmitting,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(
                hintText: 'Contoh: Prelove Bali Vintage',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.length < 3) {
                  return 'Nama toko minimal 3 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildLabel('Nomor HP Aktif (10–15 Digit) *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _phoneController,
              enabled: !isSubmitting,
              keyboardType: TextInputType.phone,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(15),
              ],
              decoration: _inputDecoration(hintText: 'Contoh: 081234567890'),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (!RegExp(r'^\d{10,15}$').hasMatch(trimmed)) {
                  return 'Nomor HP wajib berupa 10 hingga 15 digit angka.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildLabel('Kota / Kabupaten *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _cityController,
              enabled: !isSubmitting,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(hintText: 'Contoh: Buleleng'),
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return 'Kota wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildLabel('Alamat Lengkap Toko *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _addressController,
              enabled: !isSubmitting,
              maxLines: 3,
              decoration: _inputDecoration(
                hintText: 'Jalan, nomor rumah, kecamatan, kode pos',
              ),
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return 'Alamat lengkap wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            VerificationDocPicker(
              title: 'Foto KTP *',
              subtitle: 'Gunakan gambar dummy/samaran saat pengujian demo',
              bytes: provider.idCardBytes,
              isDisabled: isSubmitting,
              picker: _picker,
              fallbackPathHint: provider.request?.idCardImagePath,
              onPicked: (picked) => provider.setIdCardImage(
                bytes: picked.bytes,
                fileName: picked.fileName,
                path: picked.path,
              ),
              onClear: provider.clearIdCardImage,
              onPickError: (msg) => _showSnackBar(msg, isError: true),
            ),
            const SizedBox(height: 12),
            VerificationDocPicker(
              title: 'Foto Selfie + KTP *',
              subtitle: 'Pastikan wajah dan dokumen terlihat jelas',
              bytes: provider.selfieBytes,
              isDisabled: isSubmitting,
              picker: _picker,
              fallbackPathHint: provider.request?.selfieImagePath,
              onPicked: (picked) => provider.setSelfieImage(
                bytes: picked.bytes,
                fileName: picked.fileName,
                path: picked.path,
              ),
              onClear: provider.clearSelfieImage,
              onPickError: (msg) => _showSnackBar(msg, isError: true),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _acceptedTerms,
              activeColor: PreloveColors.primary,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Saya menyatakan data yang diisi benar dan menyetujui syarat & ketentuan verifikasi seller Prelove.id.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: PreloveColors.textPrimary,
                ),
              ),
              onChanged: isSubmitting
                  ? null
                  : (value) => setState(() => _acceptedTerms = value ?? false),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : () => _handleSubmit(provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified_user_outlined, size: 19),
                label: Text(
                  isSubmitting
                      ? 'Mengirim...'
                      : (status == SellerVerificationStatus.rejected
                          ? 'Ajukan Ulang Verifikasi'
                          : 'Ajukan Verifikasi'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (provider.isEditingResubmit) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton(
                  onPressed: isSubmitting ? null : provider.exitEditMode,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PreloveColors.textPrimary,
                    side: const BorderSide(color: PreloveColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Batal Ubah'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: PreloveColors.textPrimary,
      ),
    );
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: PreloveColors.textMuted,
      ),
      filled: true,
      fillColor: PreloveColors.surfaceSubtle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.primary, width: 1.3),
      ),
    );
  }
}

class _DemoPrivacyNoticeBanner extends StatelessWidget {
  const _DemoPrivacyNoticeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.privacy_tip_outlined,
            size: 19,
            color: Color(0xFF1D4ED8),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demo Pengujian & Privasi: Gunakan data dan foto dummy/samaran saat pengujian UAS. '
              'Foto KTP/selfie tidak diunggah ke bucket publik product-images dan disimpan aman secara lokal.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: Color(0xFF1E3A8A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WebSessionNoteBanner extends StatelessWidget {
  const _WebSessionNoteBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Text(
        'Catatan Web: Pengajuan verifikasi disimpan sementara selama sesi browser aktif. '
        'Penyimpanan SQLite permanen aktif di perangkat Android/mobile.',
        style: TextStyle(
          fontSize: 11.5,
          height: 1.35,
          color: Color(0xFF92400E),
        ),
      ),
    );
  }
}

class _RequirementCheck extends StatelessWidget {
  const _RequirementCheck({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 15,
            color: PreloveColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: PreloveColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: PreloveColors.textSecondary,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontSize: 12.5, color: PreloveColors.textSecondary),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
