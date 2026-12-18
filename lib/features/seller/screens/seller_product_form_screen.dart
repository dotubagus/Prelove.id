import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../../auth_profile/providers/profile_provider.dart';
import '../../auth_profile/screens/profile_screen.dart';
import '../models/product_draft.dart';
import '../models/seller_product.dart';
import '../providers/seller_product_form_provider.dart';
import '../repositories/seller_product_form_repository.dart';
import '../widgets/seller_draft_section.dart';

/// Screen 11: Form Tambah/Edit Produk (Kamera/Galeri + Supabase Storage + Draft SQLite).
/// Mengikuti arsitektur satu arah: Screen -> Provider -> Repository.
class SellerProductFormScreen extends StatelessWidget {
  const SellerProductFormScreen({
    super.key,
    this.initialProduct,
    this.provider,
    this.repository,
    this.imagePicker,
  });

  final SellerProduct? initialProduct;
  final SellerProductFormProvider? provider;
  final SellerProductFormRepository? repository;
  final ImagePicker? imagePicker;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<SellerProductFormProvider>.value(
        value: provider!,
        child: _SellerProductFormView(
          initialProduct: initialProduct,
          imagePicker: imagePicker,
        ),
      );
    }

    SellerProductFormProvider? existingProvider;
    try {
      existingProvider =
          Provider.of<SellerProductFormProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return _SellerProductFormView(
        initialProduct: initialProduct,
        imagePicker: imagePicker,
      );
    }

    return ChangeNotifierProvider<SellerProductFormProvider>(
      create: (_) => SellerProductFormProvider(
        repository: repository ?? SupabaseSellerProductFormRepository(),
      )..loadDrafts(),
      child: _SellerProductFormView(
        initialProduct: initialProduct,
        imagePicker: imagePicker,
      ),
    );
  }
}

class _SellerProductFormView extends StatefulWidget {
  const _SellerProductFormView({
    this.initialProduct,
    this.imagePicker,
  });

  final SellerProduct? initialProduct;
  final ImagePicker? imagePicker;

  @override
  State<_SellerProductFormView> createState() => _SellerProductFormViewState();
}

class _SellerProductFormViewState extends State<_SellerProductFormView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final ImagePicker _picker;

  String _fallbackCity = '';

  late String _selectedCategory;
  late String _selectedCondition;
  late bool _isNegotiable;

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String? _selectedImageContentType;
  String? _selectedLocalImagePath;
  int? _activeDraftId;

  bool get _isEditMode => widget.initialProduct != null;

  @override
  void initState() {
    super.initState();
    final product = widget.initialProduct;
    _picker = widget.imagePicker ?? ImagePicker();

    _titleController = TextEditingController(text: product?.title ?? '');
    _descriptionController =
        TextEditingController(text: product?.description ?? '');
    _priceController = TextEditingController(
      text: product != null ? product.price.toString() : '',
    );
    _fallbackCity = product?.city ?? '';
    _stockController = TextEditingController(
      text: product != null ? product.stock.toString() : '1',
    );

    _selectedCategory = normalizeSellerCategory(product?.category);
    _selectedCondition = normalizeSellerCondition(product?.condition);
    _isNegotiable = product?.isNegotiable ?? false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileProvider = _maybeProfileProvider(listen: false);
      if (profileProvider != null &&
          profileProvider.profile == null &&
          !profileProvider.isLoading) {
        profileProvider.loadProfile();
      }
    });
  }

  ProfileProvider? _maybeProfileProvider({required bool listen}) {
    try {
      return Provider.of<ProfileProvider>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  String _resolveSellerCity({required bool listen}) {
    final profileCity =
        _maybeProfileProvider(listen: listen)?.profile?.city?.trim() ?? '';
    if (profileCity.isNotEmpty) return profileCity;
    return _fallbackCity.trim();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceSheet() async {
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
                const Text(
                  'Pilih Sumber Foto Produk',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: PreloveColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                if (kIsWeb)
                  const Text(
                    'Pada browser Web, kamera bergantung pada dukungan perangkat; galeri akan membuka pemilih file.',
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

    if (source == null || !mounted) return;
    await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showSnackBar(
          'Foto yang dipilih kosong. Silakan pilih foto lain.',
          isError: true,
        );
        return;
      }

      final fileName =
          picked.name.isNotEmpty ? picked.name : 'product_${DateTime.now().millisecondsSinceEpoch}.jpg';

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = fileName;
        _selectedImageContentType =
            SupabaseSellerProductFormRepository.inferImageContentType(fileName);
        _selectedLocalImagePath = picked.path;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code.toLowerCase();
      if (code.contains('camera_access_denied') ||
          code.contains('photo_access_denied') ||
          code.contains('permission')) {
        _showSnackBar(
          'Izin kamera/galeri ditolak. Aktifkan izin di pengaturan perangkat Anda.',
          isError: true,
        );
      } else {
        _showSnackBar(
          'Tidak dapat mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}: ${e.message ?? e.code}',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(
        'Gagal mengambil gambar. Silakan coba pilih lewat galeri.',
        isError: true,
      );
    }
  }

  void _clearSelectedImage() {
    setState(() {
      _selectedImageBytes = null;
      _selectedImageName = null;
      _selectedImageContentType = null;
      _selectedLocalImagePath = null;
    });
  }

  Future<void> _submitForm(SellerProductFormProvider provider) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final sellerCity = _resolveSellerCity(listen: false);
    if (sellerCity.isEmpty) {
      _showSnackBar(
        'Kota penjual di Profil belum diatur. Silakan lengkapi lokasi di Profil terlebih dahulu.',
        isError: true,
      );
      return;
    }
    FocusScope.of(context).unfocus();

    final price = int.parse(_priceController.text.trim());
    final stock = int.parse(_stockController.text.trim());

    final result = await provider.submitProduct(
      existingProduct: widget.initialProduct,
      sourceDraftId: _activeDraftId,
      title: _titleController.text,
      description: _descriptionController.text,
      category: _selectedCategory,
      condition: _selectedCondition,
      price: price,
      isNegotiable: _isNegotiable,
      city: sellerCity,
      stock: stock,
      imageBytes: _selectedImageBytes,
      imageFileName: _selectedImageName,
      imageContentType: _selectedImageContentType,
      localImagePath: _selectedLocalImagePath,
    );

    if (!mounted) return;

    if (result.product != null) {
      _showSnackBar(
        provider.successMessage ?? 'Produk berhasil disimpan.',
      );
      Navigator.of(context).pop(true);
      return;
    }

    if (result.savedAsOfflineDraft) {
      _showSnackBar(
        provider.successMessage ??
            'Koneksi terputus. Produk disimpan sebagai draft lokal.',
      );
      return;
    }

    if (provider.errorMessage != null) {
      _showSnackBar(provider.errorMessage!, isError: true);
    }
  }

  Future<void> _saveDraftManually(SellerProductFormProvider provider) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final sellerCity = _resolveSellerCity(listen: false);
    if (sellerCity.isEmpty) {
      _showSnackBar(
        'Kota penjual di Profil belum diatur. Silakan lengkapi lokasi di Profil terlebih dahulu.',
        isError: true,
      );
      return;
    }
    FocusScope.of(context).unfocus();

    final price = int.parse(_priceController.text.trim());
    final saved = await provider.saveAsDraft(
      draftId: _activeDraftId,
      title: _titleController.text,
      description: _descriptionController.text,
      category: _selectedCategory,
      condition: _selectedCondition,
      price: price,
      isNegotiable: _isNegotiable,
      city: sellerCity,
      localImagePath: _selectedLocalImagePath,
      imageBytes: _selectedImageBytes,
      imageFileName: _selectedImageName,
      imageContentType: _selectedImageContentType,
    );

    if (!mounted) return;

    if (saved) {
      _showSnackBar(
        provider.successMessage ?? 'Produk disimpan ke draft lokal.',
      );
    } else if (provider.errorMessage != null) {
      _showSnackBar(provider.errorMessage!, isError: true);
    }
  }

  Future<void> _handleRetryDraft(
    SellerProductFormProvider provider,
    ProductDraft draft,
  ) async {
    final created = await provider.retryDraft(draft);
    if (!mounted) return;

    if (created != null) {
      _showSnackBar(
        provider.successMessage ?? 'Draft berhasil dikirim ulang ke katalog.',
      );
      if (!_isEditMode && _activeDraftId == draft.id) {
        _activeDraftId = null;
      }
    } else if (provider.errorMessage != null) {
      _showSnackBar(provider.errorMessage!, isError: true);
    }
  }

  Future<void> _handleDeleteDraft(
    SellerProductFormProvider provider,
    ProductDraft draft,
  ) async {
    final draftId = draft.id;
    if (draftId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Hapus Draft?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        content: Text(
          'Draft "${draft.title}" akan dihapus dari penyimpanan lokal.',
          style: const TextStyle(
            fontSize: 13.5,
            color: PreloveColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final deleted = await provider.deleteDraft(draftId);
    if (!mounted) return;

    if (deleted) {
      if (_activeDraftId == draftId) {
        setState(() => _activeDraftId = null);
      }
      _showSnackBar(provider.successMessage ?? 'Draft berhasil dihapus.');
    } else if (provider.errorMessage != null) {
      _showSnackBar(provider.errorMessage!, isError: true);
    }
  }

  void _loadDraftIntoForm(ProductDraft draft) {
    setState(() {
      _activeDraftId = draft.id;
      _titleController.text = draft.title;
      _descriptionController.text = draft.description ?? '';
      _priceController.text = draft.price.toString();
      _fallbackCity = draft.city;
      _stockController.text = '1';
      _selectedCategory = normalizeSellerCategory(draft.category);
      _selectedCondition = normalizeSellerCondition(draft.condition);
      _isNegotiable = draft.isNegotiable;
      _selectedLocalImagePath = draft.localImagePath;
      _selectedImageBytes = null;
      _selectedImageName = null;
      _selectedImageContentType = null;
    });

    _showSnackBar(
      'Draft "${draft.title}" dimuat ke form. Pilih ulang foto jika diperlukan.',
    );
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
    return Consumer<SellerProductFormProvider>(
      builder: (context, provider, _) {
        final isSubmitting = provider.isSubmitting;

        return Scaffold(
          backgroundColor: PreloveColors.surfaceSubtle,
          appBar: AppBar(
            backgroundColor: PreloveColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: Text(
              _isEditMode ? 'Edit Produk' : 'Tambah Produk',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: PreloveColors.textPrimary,
              ),
            ),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(color: PreloveColors.border, height: 1),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (provider.isProductOfflineSaved &&
                      provider.successMessage != null) ...[
                    _StatusBanner(
                      message: provider.successMessage!,
                      isWarning: true,
                    ),
                    const SizedBox(height: 12),
                  ] else if (provider.errorMessage != null) ...[
                    _StatusBanner(
                      message: provider.errorMessage!,
                      isWarning: false,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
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
                          _buildImageSection(isSubmitting),
                          const SizedBox(height: 16),
                          _buildLabel('Judul Produk *'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _titleController,
                            enabled: !isSubmitting,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              hintText: 'Contoh: Jaket Denim Levi\'s Vintage',
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Judul produk wajib diisi.';
                              }
                              if (trimmed.length < 3) {
                                return 'Judul produk minimal 3 karakter.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _buildLabel('Deskripsi Produk'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _descriptionController,
                            enabled: !isSubmitting,
                            maxLines: 3,
                            decoration: _inputDecoration(
                              hintText:
                                  'Jelaskan ukuran, bahan, minus pemakaian, atau detail lainnya (opsional)',
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildLabel('Kategori *'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            key: ValueKey<String>(_selectedCategory),
                            initialValue: _selectedCategory,
                            decoration: _inputDecoration(),
                            items: sellerProductCategories
                                .map(
                                  (cat) => DropdownMenuItem<String>(
                                    value: cat,
                                    child: Text(cat),
                                  ),
                                )
                                .toList(),
                            onChanged: isSubmitting
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => _selectedCategory = value);
                                    }
                                  },
                          ),
                          const SizedBox(height: 14),
                          _buildLabel('Kondisi Barang *'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: sellerProductConditions.map((cond) {
                              final selected = _selectedCondition == cond;
                              return ChoiceChip(
                                label: Text(
                                  cond,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? PreloveColors.primary
                                        : PreloveColors.textSecondary,
                                  ),
                                ),
                                selected: selected,
                                onSelected: isSubmitting
                                    ? null
                                    : (_) => setState(
                                          () => _selectedCondition = cond,
                                        ),
                                selectedColor: PreloveColors.primaryLight,
                                backgroundColor: PreloveColors.surfaceSubtle,
                                side: BorderSide(
                                  color: selected
                                      ? PreloveColors.primary
                                      : PreloveColors.border,
                                ),
                                showCheckmark: false,
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Harga (Rupiah) *'),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _priceController,
                                      enabled: !isSubmitting,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: <TextInputFormatter>[
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: _inputDecoration(
                                        hintText: '150000',
                                        prefixText: 'Rp ',
                                      ),
                                      validator: (value) {
                                        final trimmed = value?.trim() ?? '';
                                        if (trimmed.isEmpty) {
                                          return 'Harga wajib diisi.';
                                        }
                                        final parsed = int.tryParse(trimmed);
                                        if (parsed == null || parsed <= 0) {
                                          return 'Harga harus > 0.';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Stok *'),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _stockController,
                                      enabled: !isSubmitting,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: <TextInputFormatter>[
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: _inputDecoration(
                                        hintText: '1',
                                      ),
                                      validator: (value) {
                                        final trimmed = value?.trim() ?? '';
                                        if (trimmed.isEmpty) {
                                          return 'Wajib diisi.';
                                        }
                                        final parsed = int.tryParse(trimmed);
                                        if (parsed == null || parsed < 0) {
                                          return 'Minimal 0.';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildLabel('Lokasi Penjual'),
                          const SizedBox(height: 6),
                          Builder(
                            builder: (context) {
                              final sellerCity =
                                  _resolveSellerCity(listen: true);
                              final hasCity = sellerCity.isNotEmpty;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: hasCity
                                      ? PreloveColors.surfaceSubtle
                                      : const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: hasCity
                                        ? PreloveColors.border
                                        : const Color(0xFFFDE68A),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: 20,
                                      color: hasCity
                                          ? PreloveColors.primary
                                          : const Color(0xFFD97706),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            hasCity
                                                ? sellerCity
                                                : 'Lokasi belum diatur di Profil',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: PreloveColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            hasCity
                                                ? 'Otomatis mengikuti lokasi akun penjual di Profil'
                                                : 'Atur kota di Profil agar otomatis terpasang',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color:
                                                  PreloveColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: isSubmitting
                                          ? null
                                          : () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      const ProfileScreen(),
                                                ),
                                              );
                                            },
                                      style: TextButton.styleFrom(
                                        foregroundColor: PreloveColors.primary,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(hasCity ? 'Ubah' : 'Atur'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Material(
                            color: PreloveColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                            clipBehavior: Clip.antiAlias,
                            child: SwitchListTile.adaptive(
                              value: _isNegotiable,
                              activeTrackColor: PreloveColors.primary,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              title: const Text(
                                'Bisa Nego',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: PreloveColors.textPrimary,
                                ),
                              ),
                              subtitle: const Text(
                                'Izinkan pembeli menawar harga lewat chat',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: PreloveColors.textSecondary,
                                ),
                              ),
                              onChanged: isSubmitting
                                  ? null
                                  : (value) =>
                                      setState(() => _isNegotiable = value),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: isSubmitting
                                  ? null
                                  : () => _submitForm(provider),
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
                                  : const Icon(Icons.cloud_done_outlined, size: 19),
                              label: Text(
                                isSubmitting
                                    ? 'Menyimpan...'
                                    : (_isEditMode
                                        ? 'Simpan Perubahan'
                                        : 'Simpan Produk'),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          if (!_isEditMode) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed: isSubmitting
                                    ? null
                                    : () => _saveDraftManually(provider),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: PreloveColors.textPrimary,
                                  side: const BorderSide(
                                    color: PreloveColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.save_as_outlined,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Simpan sebagai Draft',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!_isEditMode) ...[
                    const SizedBox(height: 16),
                    SellerDraftSection(
                      drafts: provider.drafts,
                      isLoading: provider.isLoadingDrafts,
                      isSubmittingForm: provider.isSubmitting,
                      isProcessingDraft: provider.isDraftProcessing,
                      onRefresh: provider.loadDrafts,
                      onRetryDraft: (draft) =>
                          _handleRetryDraft(provider, draft),
                      onDeleteDraft: (draft) =>
                          _handleDeleteDraft(provider, draft),
                      onLoadDraftToForm: _loadDraftIntoForm,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageSection(bool isSubmitting) {
    final existingImageUrl = widget.initialProduct?.imageUrl?.trim();
    final hasMemoryImage = _selectedImageBytes != null;
    final hasNetworkImage =
        !hasMemoryImage && existingImageUrl != null && existingImageUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Foto Produk'),
        const SizedBox(height: 8),
        InkWell(
          onTap: isSubmitting ? null : _showImageSourceSheet,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: PreloveColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PreloveColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasMemoryImage
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        _selectedImageBytes!,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.black54,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed:
                                isSubmitting ? null : _clearSelectedImage,
                          ),
                        ),
                      ),
                    ],
                  )
                : hasNetworkImage
                    ? Image.network(
                        existingImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _ImagePlaceholder(
                          label: 'Gagal memuat foto lama. Ketuk untuk ganti.',
                        ),
                      )
                    : const _ImagePlaceholder(
                        label: 'Ketuk untuk ambil foto dari Kamera atau Galeri',
                      ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              onPressed: isSubmitting ? null : _showImageSourceSheet,
              style: TextButton.styleFrom(
                foregroundColor: PreloveColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.add_a_photo_outlined, size: 17),
              label: Text(
                hasMemoryImage || hasNetworkImage
                    ? 'Ganti Foto'
                    : 'Pilih Foto',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_selectedLocalImagePath != null && !hasMemoryImage) ...[
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Draft menyimpan path foto lokal sebelumnya.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: PreloveColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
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

  InputDecoration _inputDecoration({
    String? hintText,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixText: prefixText,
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

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.add_photo_alternate_outlined,
          size: 38,
          color: PreloveColors.textMuted,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: PreloveColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isWarning,
  });

  final String message;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWarning ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isWarning ? const Color(0xFFFCD34D) : const Color(0xFFFCA5A5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning
                ? Icons.cloud_off_rounded
                : Icons.error_outline_rounded,
            size: 18,
            color:
                isWarning ? const Color(0xFFB45309) : const Color(0xFFDC2626),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: isWarning
                    ? const Color(0xFF92400E)
                    : const Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
