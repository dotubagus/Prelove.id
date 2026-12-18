import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// Halaman Pengaturan Profil Akun & Ubah Kata Sandi (dibuka dari menu Akun Saya).
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9._]{3,30}$');
  static final RegExp _phoneRegex = RegExp(r'^[0-9+][0-9\s-]{7,15}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _passwordFormKey = GlobalKey<FormState>();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _seededProfileId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ProfileProvider>();
      _seedControllers(provider, force: true);
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _seedControllers(ProfileProvider provider, {bool force = false}) {
    final profile = provider.profile;
    if (profile == null) return;
    if (!force && _seededProfileId == profile.id) return;
    _fullNameController.text = profile.fullName;
    _usernameController.text = profile.username ?? '';
    _phoneController.text = profile.phone ?? '';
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

  String? _validateFullName(String? value) {
    if ((value?.trim() ?? '').isEmpty) return 'Nama lengkap wajib diisi';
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

  Future<void> _showAvatarSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil Foto dari Kamera'),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || source == null) return;

    final uploaded = await context.read<ProfileProvider>().uploadAvatar(
          source: source,
          fallbackFullName: _fullNameController.text.trim(),
        );
    if (!mounted || !uploaded) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _saveProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    final existing = profileProvider.profile;

    final success = await profileProvider.saveProfile(
      fullName: _fullNameController.text.trim(),
      username: _usernameController.text.trim(),
      phone: _phoneController.text.trim(),
      city: existing?.city ?? '',
      address: existing?.address ?? '',
    );

    if (!mounted || !success) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Profil akun berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _updatePassword() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoading) return;
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    final updated =
        await authProvider.updatePassword(_newPasswordController.text);
    if (!mounted) return;

    if (updated) {
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Kata sandi berhasil diperbarui.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(authProvider.errorMessage!),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    _seedControllers(profileProvider);

    final profile = profileProvider.profile;
    final isSaving = profileProvider.isSaving;
    final isUploadingAvatar = profileProvider.isUploadingAvatar;
    final isUpdatingPassword = authProvider.isLoading;
    final email = profile?.email ?? authProvider.currentUser?.email ?? '-';
    final avatarUrl = profile?.avatarUrl;
    final initials = ((profile?.fullName ?? '').trim().isNotEmpty
            ? profile!.fullName.trim()[0]
            : 'P')
        .toUpperCase();

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        title: const Text(
          'Pengaturan Profil',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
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
                        const Text(
                          'Pengaturan Profil Akun',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Kelola informasi publik dan kredensial utama keamanan Anda.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: PreloveColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: PreloveColors.border),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: PreloveColors.primary,
                                backgroundImage: (avatarUrl != null &&
                                        avatarUrl.isNotEmpty)
                                    ? NetworkImage(avatarUrl)
                                    : null,
                                child:
                                    (avatarUrl == null || avatarUrl.isEmpty)
                                        ? Text(
                                            initials,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          )
                                        : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: (isSaving ||
                                              isUploadingAvatar)
                                          ? null
                                          : _showAvatarSourceSheet,
                                      icon: isUploadingAvatar
                                          ? const SizedBox(
                                              width: 15,
                                              height: 15,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.photo_camera_outlined,
                                              size: 17,
                                            ),
                                      label: Text(
                                        isUploadingAvatar
                                            ? 'Mengunggah...'
                                            : 'Pilih Foto Baru',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            PreloveColors.textPrimary,
                                        backgroundColor:
                                            PreloveColors.background,
                                        side: const BorderSide(
                                          color: PreloveColors.border,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Format JPEG, PNG atau JPG. Maksimum 2MB.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: PreloveColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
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
                            hint: 'contoh: bagus_prelove',
                            icon: Icons.alternate_email_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: email,
                          key: ValueKey('settings_email_$email'),
                          enabled: false,
                          decoration: _inputDecoration(
                            label: 'Alamat Email',
                            icon: Icons.email_outlined,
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
                            label: 'Nomor HP / WhatsApp',
                            hint: '081234567890',
                            icon: Icons.phone_outlined,
                          ),
                        ),
                        if (profileProvider.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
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
                            onPressed: isSaving ? null : _saveProfile,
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
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PreloveColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PreloveColors.border),
                  ),
                  child: Form(
                    key: _passwordFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Ubah Kata Sandi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: PreloveColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _oldPasswordController,
                          enabled: !isUpdatingPassword,
                          obscureText: true,
                          decoration: _inputDecoration(
                            label: 'Password Lama',
                            icon: Icons.lock_outline_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _newPasswordController,
                          enabled: !isUpdatingPassword,
                          obscureText: true,
                          validator: (value) {
                            final text = value ?? '';
                            if (text.isEmpty) return 'Password baru wajib diisi';
                            if (text.length < 6) return 'Minimal 6 karakter';
                            return null;
                          },
                          decoration: _inputDecoration(
                            label: 'Password Baru',
                            icon: Icons.lock_reset_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmPasswordController,
                          enabled: !isUpdatingPassword,
                          obscureText: true,
                          validator: (value) {
                            if ((value ?? '') != _newPasswordController.text) {
                              return 'Konfirmasi password tidak sama';
                            }
                            return null;
                          },
                          decoration: _inputDecoration(
                            label: 'Konfirmasi Password Baru',
                            icon: Icons.lock_outline_rounded,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed:
                                isUpdatingPassword ? null : _updatePassword,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              isUpdatingPassword
                                  ? 'Memperbarui...'
                                  : 'Perbarui Sandi',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
