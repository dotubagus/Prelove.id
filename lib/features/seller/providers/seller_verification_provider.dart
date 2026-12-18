import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/seller_verification.dart';
import '../repositories/seller_product_repository.dart';
import '../repositories/seller_verification_repository.dart';

/// State management (`ChangeNotifier`) untuk Screen 14: Verifikasi Seller.
class SellerVerificationProvider extends ChangeNotifier {
  SellerVerificationProvider({
    required this._repository,
  });

  final SellerVerificationRepository _repository;

  SellerVerificationProfile? _profile;
  SellerVerificationRequest? _request;

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isAuthRequired = false;
  bool _isEditingResubmit = false;

  String? _errorMessage;
  String? _actionErrorMessage;
  String? _successMessage;
  String? _lastNotifiedStatus;

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _notificationsInitialized = false;

  Uint8List? _idCardBytes;
  String? _idCardName;
  String? _idCardPath;

  Uint8List? _selfieBytes;
  String? _selfieName;
  String? _selfiePath;

  bool _isDisposed = false;

  SellerVerificationProfile? get profile => _profile;
  SellerVerificationRequest? get request => _request;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isAuthRequired => _isAuthRequired;
  bool get isEditingResubmit => _isEditingResubmit;

  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get successMessage => _successMessage;

  Uint8List? get idCardBytes => _idCardBytes;
  String? get idCardName => _idCardName;
  String? get idCardPath => _idCardPath;

  Uint8List? get selfieBytes => _selfieBytes;
  String? get selfieName => _selfieName;
  String? get selfiePath => _selfiePath;

  /// Aturan sinkronisasi: status `is_verified = true` atau
  /// `seller_verification_status == 'rejected'` di `public.profiles`
  /// selalu menang atas status lokal.
  SellerVerificationStatus get effectiveStatus {
    if (_profile?.isVerified == true) {
      return SellerVerificationStatus.verified;
    }
    if (_profile?.sellerVerificationStatus.toLowerCase() == 'rejected') {
      return SellerVerificationStatus.rejected;
    }
    return _request?.status ?? SellerVerificationStatus.notSubmitted;
  }

  void clearMessages() {
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();
  }

  void setIdCardImage({
    required Uint8List bytes,
    required String fileName,
    required String path,
  }) {
    _idCardBytes = bytes;
    _idCardName = fileName;
    _idCardPath = path;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void clearIdCardImage() {
    _idCardBytes = null;
    _idCardName = null;
    _idCardPath = null;
    _safeNotify();
  }

  void setSelfieImage({
    required Uint8List bytes,
    required String fileName,
    required String path,
  }) {
    _selfieBytes = bytes;
    _selfieName = fileName;
    _selfiePath = path;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void clearSelfieImage() {
    _selfieBytes = null;
    _selfieName = null;
    _selfiePath = null;
    _safeNotify();
  }

  void enterEditMode() {
    if (effectiveStatus == SellerVerificationStatus.verified) return;
    _isEditingResubmit = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();
  }

  void exitEditMode() {
    _isEditingResubmit = false;
    _actionErrorMessage = null;
    _safeNotify();
  }

  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    _isAuthRequired = false;
    _safeNotify();

    try {
      final loadedProfile = await _repository.fetchSellerProfileStatus();
      _profile = loadedProfile;

      var loadedRequest =
          await _repository.loadVerificationRequest(loadedProfile.id);

      final remoteStatus = loadedProfile.sellerVerificationStatus.toLowerCase();
      if (remoteStatus == 'rejected' && loadedRequest != null) {
        loadedRequest = loadedRequest.copyWith(
          status: SellerVerificationStatus.rejected,
          reviewNote:
              'Pengajuan verifikasi seller Anda ditolak oleh Admin. Periksa kembali NPWP/NIK dan Foto KTP lalu ajukan ulang.',
          updatedAt: DateTime.now(),
        );
      } else if (loadedProfile.isVerified && loadedRequest != null) {
        loadedRequest = loadedRequest.copyWith(
          status: SellerVerificationStatus.verified,
          updatedAt: DateTime.now(),
        );
      }

      _request = loadedRequest;

      if (remoteStatus == 'rejected' && _lastNotifiedStatus != 'rejected') {
        _lastNotifiedStatus = 'rejected';
        await _showStatusNotification(
          title: 'Verifikasi Seller Ditolak oleh Admin',
          body:
              'Pengajuan toko Anda perlu diperbaiki. Periksa kembali NPWP/NIK dan Foto KTP lalu ajukan ulang.',
        );
      } else if (loadedProfile.isVerified &&
          _lastNotifiedStatus != 'verified') {
        _lastNotifiedStatus = 'verified';
        await _showStatusNotification(
          title: 'Selamat! Akun Seller Disetujui',
          body:
              'Verifikasi toko Anda telah disetujui Admin. Fitur Toko Saya kini aktif.',
        );
      }

      if (loadedRequest != null) {
        if (loadedRequest.hasIdCardPath) {
          _idCardPath = loadedRequest.idCardImagePath;
          _idCardBytes = await _repository.readLocalImage(
            loadedRequest.idCardImagePath!,
            webUserId: loadedProfile.id,
            isIdCard: true,
          );
        }
        if (loadedRequest.hasSelfiePath) {
          _selfiePath = loadedRequest.selfieImagePath;
          _selfieBytes = await _repository.readLocalImage(
            loadedRequest.selfieImagePath!,
            webUserId: loadedProfile.id,
            isIdCard: false,
          );
        }
      }
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
      _isAuthRequired = e.isAuthError;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat status verifikasi seller.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Validasi aturan bisnis pengajuan verifikasi sebelum disimpan.
  String? validateSubmission({
    required String fullNameOnId,
    required String nik,
    required String storeName,
    required String phone,
    required String city,
    required String address,
    required bool acceptedTerms,
  }) {
    if (fullNameOnId.trim().length < 3) {
      return 'Nama sesuai KTP wajib diisi minimal 3 karakter.';
    }
    if (!RegExp(r'^\d{15,16}$').hasMatch(nik.trim())) {
      return 'NIK / NPWP wajib berupa 15 hingga 16 digit angka.';
    }
    if (storeName.trim().length < 3) {
      return 'Nama toko wajib diisi minimal 3 karakter.';
    }
    if (!RegExp(r'^\d{10,15}$').hasMatch(phone.trim())) {
      return 'Nomor HP wajib berupa angka 10 hingga 15 digit.';
    }
    if (city.trim().isEmpty) {
      return 'Kota asal toko wajib diisi.';
    }
    if (address.trim().isEmpty) {
      return 'Alamat lengkap wajib diisi.';
    }
    if (_idCardBytes == null || _idCardBytes!.isEmpty) {
      return 'Foto KTP (atau gambar dummy demo) wajib diunggah.';
    }
    if (_selfieBytes == null || _selfieBytes!.isEmpty) {
      return 'Foto Selfie dengan KTP (atau gambar dummy demo) wajib diunggah.';
    }
    if (!acceptedTerms) {
      return 'Anda wajib menyetujui syarat dan ketentuan verifikasi seller.';
    }
    return null;
  }

  Future<bool> submitRequest({
    required String fullNameOnId,
    required String nik,
    required String storeName,
    required String phone,
    required String city,
    required String address,
    required bool acceptedTerms,
  }) async {
    if (_isSubmitting) return false;

    var userId = _profile?.id;
    if (userId == null || userId.isEmpty) {
      try {
        _profile = await _repository.fetchSellerProfileStatus();
        userId = _profile?.id;
      } catch (_) {
        userId = null;
      }
    }
    if (userId == null || userId.isEmpty) {
      _actionErrorMessage =
          'Sesi pengguna tidak ditemukan. Silakan masuk terlebih dahulu.';
      _safeNotify();
      return false;
    }

    if (effectiveStatus == SellerVerificationStatus.verified) {
      _actionErrorMessage = 'Akun toko Anda sudah berstatus Terverifikasi.';
      _safeNotify();
      return false;
    }

    final validationError = validateSubmission(
      fullNameOnId: fullNameOnId,
      nik: nik,
      storeName: storeName,
      phone: phone,
      city: city,
      address: address,
      acceptedTerms: acceptedTerms,
    );
    if (validationError != null) {
      _actionErrorMessage = validationError;
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      final now = DateTime.now();
      final payload = SellerVerificationRequest(
        userId: userId,
        storeName: storeName.trim(),
        fullNameOnId: fullNameOnId.trim(),
        maskedNik: maskNik(nik.trim()),
        phone: phone.trim(),
        city: city.trim(),
        address: address.trim(),
        idCardImagePath: _idCardPath ?? _idCardName ?? 'web_id_card',
        selfieImagePath: _selfiePath ?? _selfieName ?? 'web_selfie',
        status: SellerVerificationStatus.pending,
        reviewNote: null,
        submittedAt: _request?.submittedAt ?? now,
        updatedAt: now,
      );

      final saved = await _repository.submitVerificationRequest(
        payload,
        webIdCardBytes: _idCardBytes,
        webSelfieBytes: _selfieBytes,
      );

      _request = saved;
      _isEditingResubmit = false;
      _successMessage =
          'Pengajuan verifikasi seller berhasil disimpan dan menunggu peninjauan.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengirim pengajuan verifikasi seller.';
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<bool> cancelRequest() async {
    if (_isSubmitting) return false;

    final userId = _profile?.id;
    if (userId == null || userId.isEmpty) {
      _actionErrorMessage = 'Sesi pengguna tidak ditemukan.';
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      await _repository.cancelVerificationRequest(userId);
      _request = null;
      _isEditingResubmit = false;
      _idCardBytes = null;
      _idCardName = null;
      _idCardPath = null;
      _selfieBytes = null;
      _selfieName = null;
      _selfiePath = null;
      _successMessage = 'Pengajuan verifikasi seller berhasil dibatalkan.';
      return true;
    } on SellerRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal membatalkan pengajuan verifikasi.';
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _showStatusNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_notificationsInitialized) {
        const androidSettings =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        const settings = InitializationSettings(android: androidSettings);
        await _notificationsPlugin.initialize(settings);
        _notificationsInitialized = true;
      }

      const androidDetails = AndroidNotificationDetails(
        'prelove_seller_verification',
        'Status Verifikasi Seller',
        channelDescription:
            'Notifikasi pembaruan status verifikasi seller oleh Admin.',
        importance: Importance.high,
        priority: Priority.high,
      );
      await _notificationsPlugin.show(
        title.hashCode & 0x7FFFFFFF,
        title,
        body,
        const NotificationDetails(android: androidDetails),
      );
    } catch (_) {
      // Abaikan pada environment unit test atau perangkat tanpa layanan notifikasi.
    }
  }
}
