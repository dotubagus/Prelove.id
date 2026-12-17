import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import 'login_screen.dart';

/// Screen 3: User Profile, Shipping Address (GPS + Manual fallback), and About Team.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9._]{3,30}$');
  static final RegExp _phoneRegex = RegExp(r'^[0-9+\-\s]{8,16}$');

  static const List<String> _quickCities = [
    'DENPASAR',
    'BADUNG',
    'BULELENG',
    'GIANYAR',
    'TABANAN',
    'JEMBRANA',
  ];

  static const List<Map<String, String>> _teamMembers = [
    {
      'name': 'Dewa Putu Bagus Mahadinata',
      'role': 'Ketua • Core, Supabase, Auth & Profil',
    },
    {
      'name': 'I Made Duta Aryawan',
      'role': 'Katalog, Pencarian, Filter & Wishlist SQLite',
    },
    {
      'name': 'I Kadek Rica Cahyani',
      'role': 'Chat Nego, Keranjang, Checkout & Pesanan',
    },
    {
      'name': 'Derren Wardhana',
      'role': 'Dashboard Toko, Kamera Produk & Kurir',
    },
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  bool _controllersSeeded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialProfile();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    await profileProvider.loadProfile();
    if (!mounted) return;
    _seedControllers(profileProvider);
  }

  void _seedControllers(ProfileProvider provider) {
    final profile = provider.profile;
    if (profile == null || _controllersSeeded) return;
    _fullNameController.text = profile.fullName;
    _usernameController.text = profile.username ?? '';
    _phoneController.text = profile.phone ?? '';
    _cityController.text = profile.city ?? '';
    _addressController.text = profile.address ?? '';
    _controllersSeeded = true;
  }

  String? _validateFullName(String? value) {
    if ((value?.trim() ?? '').isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    return null;
  }

  String? _validateUsername(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_usernameRegex.hasMatch(trimmed)) {
      return 'Username 3-30 karakter (huruf, angka, titik, atau _)';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_phoneRegex.hasMatch(trimmed)) {
      return 'Nomor HP tidak valid (8-16 digit)';
    }
    return null;
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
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

  Future<void> _detectGps() async {
    final profileProvider = context.read<ProfileProvider>();
    final note = await profileProvider.detectGpsAddressNote();
    if (!mounted || note == null) return;

    final currentAddress = _addressController.text.trim();
    if (currentAddress.isEmpty) {
      _addressController.text = note;
    } else if (!currentAddress.contains('Titik GPS:')) {
      _addressController.text = '$currentAddress\n$note';
    }
  }

  Future<void> _saveProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.isSaving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final success = await profileProvider.saveProfile(
      fullName: _fullNameController.text.trim(),
      username: _usernameController.text.trim(),
      phone: _phoneController.text.trim(),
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

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    final profile = profileProvider.profile;
    final isLoading = profileProvider.isLoading;
    final isSaving = profileProvider.isSaving;
    final isLocating = profileProvider.isLocating;
    final email = profile?.email ?? authProvider.currentUser?.email ?? '-';

    if (profile != null && !_controllersSeeded) {
      _seedControllers(profileProvider);
    }

    return Scaffold(
      backgroundColor: PreloveColors.background,
      appBar: AppBar(
        title: const Text(
          'Akun & Profil',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        backgroundColor: PreloveColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: isLoading && profile == null
          ? const Center(
              child: CircularProgressIndicator(color: PreloveColors.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: PreloveColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: PreloveColors.primary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: PreloveColors.primary,
                                child: Text(
                                  (profile?.fullName.isNotEmpty ?? false)
                                      ? profile!.fullName[0].toUpperCase()
                                      : 'P',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile?.fullName.isNotEmpty ?? false
                                          ? profile!.fullName
                                          : 'Pengguna Prelove.id',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: PreloveColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: PreloveColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Data Diri',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _fullNameController,
                          enabled: !isSaving,
                          validator: _validateFullName,
                          onChanged: (_) => profileProvider.clearMessages(),
                          decoration: _inputDecoration(
                            label: 'Nama Lengkap *',
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _usernameController,
                          enabled: !isSaving,
                          validator: _validateUsername,
                          onChanged: (_) => profileProvider.clearMessages(),
                          decoration: _inputDecoration(
                            label: 'Username',
                            hint: 'contoh_username',
                            icon: Icons.alternate_email_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          enabled: !isSaving,
                          keyboardType: TextInputType.phone,
                          validator: _validatePhone,
                          onChanged: (_) => profileProvider.clearMessages(),
                          decoration: _inputDecoration(
                            label: 'Nomor HP',
                            hint: '081234567890',
                            icon: Icons.phone_outlined,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Alamat Pengiriman',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: PreloveColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed:
                                  (isSaving || isLocating) ? null : _detectGps,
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
                                isLocating ? 'Mencari...' : 'Deteksi GPS',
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
                        const SizedBox(height: 10),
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
                              border:
                                  Border.all(color: const Color(0xFFFECACA)),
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
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: isSaving ? null : _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PreloveColors.primary,
                              disabledBackgroundColor:
                                  PreloveColors.primary.withValues(alpha: 0.6),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSaving
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Menyimpan...',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  )
                                : const Text(
                                    'Simpan Profil',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Divider(color: PreloveColors.border, height: 1),
                        const SizedBox(height: 20),
                        const Text(
                          'Tentang Tim Prelove.id',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: PreloveColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: PreloveColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Prelove.id — Marketplace Fashion Preloved C2C berbasis Flutter & Supabase.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: PreloveColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              for (final member in _teamMembers)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 16,
                                        color: PreloveColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              member['name']!,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    PreloveColors.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              member['role']!,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: PreloveColors
                                                    .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: isSaving ? null : _logout,
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text(
                              'Keluar dari Akun',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFECACA)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
