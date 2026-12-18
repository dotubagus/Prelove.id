import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../providers/profile_provider.dart';

/// Halaman Alamat Pengiriman (GPS + Input Manual, dibuka dari menu Akun Saya).
class ShippingAddressScreen extends StatefulWidget {
  const ShippingAddressScreen({super.key});

  @override
  State<ShippingAddressScreen> createState() => _ShippingAddressScreenState();
}

class _ShippingAddressScreenState extends State<ShippingAddressScreen> {
  static const List<String> _quickCities = [
    'DENPASAR',
    'BADUNG',
    'BULELENG',
    'GIANYAR',
    'TABANAN',
    'JEMBRANA',
    'KARANGASEM',
    'KLUNGKUNG',
    'BANGLI',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  String? _seededProfileId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _seedControllers(context.read<ProfileProvider>(), force: true);
    });
  }

  @override
  void dispose() {
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _seedControllers(ProfileProvider provider, {bool force = false}) {
    final profile = provider.profile;
    if (profile == null) return;
    if (!force && _seededProfileId == profile.id) return;
    _cityController.text = profile.city ?? '';
    _addressController.text = profile.address ?? '';
    _seededProfileId = profile.id;
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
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
      disabledBorder: OutlineInputBorder(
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

  Future<void> _useMyLocation() async {
    final profileProvider = context.read<ProfileProvider>();
    final result = await profileProvider.detectLocation();
    if (!mounted || !result.isSuccess) return;

    setState(() {
      if (result.city != null && result.city!.isNotEmpty) {
        _cityController.text = result.city!;
      }
      if (result.address != null && result.address!.isNotEmpty) {
        _addressController.text = result.address!;
      }
    });
  }

  Future<void> _saveAddress() async {
    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    final existing = profileProvider.profile;

    final success = await profileProvider.saveProfile(
      fullName: existing?.fullName ?? '',
      username: existing?.username ?? '',
      phone: existing?.phone ?? '',
      city: _cityController.text.trim(),
      address: _addressController.text.trim(),
    );

    if (!mounted || !success) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Profil dan alamat pengiriman berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    _seedControllers(profileProvider);

    final isSaving = profileProvider.isSaving;
    final isLocating = profileProvider.isLocating;

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        title: const Text(
          'Alamat Pengiriman',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: PreloveColors.textPrimary,
          ),
        ),
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: PreloveColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PreloveColors.border),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Alamat Pengiriman',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: PreloveColors.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: (isSaving || isLocating)
                              ? null
                              : _useMyLocation,
                          icon: isLocating
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            isLocating ? 'Mencari...' : 'Gunakan lokasi saya',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: PreloveColors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (profileProvider.locationMessage != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: PreloveColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: PreloveColors.border),
                        ),
                        child: Text(
                          profileProvider.locationMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _quickCities.map((city) {
                        return ActionChip(
                          label: Text(
                            city,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          backgroundColor: PreloveColors.surfaceSubtle,
                          side: const BorderSide(color: PreloveColors.border),
                          onPressed: isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _cityController.text = city;
                                  });
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cityController,
                      enabled: !isSaving,
                      onChanged: (_) => profileProvider.clearMessages(),
                      decoration: _inputDecoration(
                        label: 'Kota / Kabupaten',
                        hint: 'Contoh: BULELENG / DENPASAR',
                        icon: Icons.location_city_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      enabled: !isSaving,
                      maxLines: 3,
                      onChanged: (_) => profileProvider.clearMessages(),
                      decoration: _inputDecoration(
                        label: 'Alamat Lengkap',
                        hint: 'Nama jalan, kecamatan, kode pos',
                        icon: Icons.home_outlined,
                      ),
                    ),
                    if (profileProvider.errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          profileProvider.errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFF991B1B),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : _saveAddress,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PreloveColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isSaving
                            ? const Text(
                                'Menyimpan...',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : const Text(
                                'Simpan Perubahan',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
