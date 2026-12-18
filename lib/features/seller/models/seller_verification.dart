/// Status pengajuan & verifikasi akun penjual.
enum SellerVerificationStatus {
  notSubmitted('not_submitted', 'Belum Mengajukan'),
  pending('pending', 'Menunggu Verifikasi'),
  verified('verified', 'Terverifikasi'),
  rejected('rejected', 'Ditolak oleh Admin');

  const SellerVerificationStatus(this.value, this.label);

  final String value;
  final String label;

  static SellerVerificationStatus fromString(String? raw) {
    switch (raw) {
      case 'pending':
        return SellerVerificationStatus.pending;
      case 'verified':
        return SellerVerificationStatus.verified;
      case 'rejected':
        return SellerVerificationStatus.rejected;
      case 'not_submitted':
      default:
        return SellerVerificationStatus.notSubmitted;
    }
  }
}

/// Informasi profil resmi yang dibaca read-only dari tabel `public.profiles`.
class SellerVerificationProfile {
  const SellerVerificationProfile({
    required this.id,
    required this.fullName,
    this.phone,
    this.city,
    this.address,
    this.role = 'user',
    this.isVerified = false,
    this.sellerVerificationStatus = 'none',
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? city;
  final String? address;
  final String role;
  final bool isVerified;
  final String sellerVerificationStatus;

  factory SellerVerificationProfile.fromMap(Map<String, dynamic> map) {
    return SellerVerificationProfile(
      id: (map['id'] ?? '').toString(),
      fullName: (map['full_name'] ?? '').toString(),
      phone: map['phone']?.toString(),
      city: map['city']?.toString(),
      address: map['address']?.toString(),
      role: (map['role'] ?? 'user').toString(),
      isVerified: map['is_verified'] == true,
      sellerVerificationStatus:
          (map['seller_verification_status'] ?? 'none').toString(),
    );
  }
}

/// Menyamarkan NIK agar hanya menampilkan 4 digit awal dan 4 digit akhir
/// (contoh: `5108••••••••0001`).
String maskNik(String rawNik) {
  final digits = rawNik.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '••••••••••••••••';
  if (digits.length >= 8) {
    final prefix = digits.substring(0, 4);
    final suffix = digits.substring(digits.length - 4);
    return '$prefix••••••••$suffix';
  }
  if (digits.length > 4) {
    return '••••${digits.substring(digits.length - 4)}';
  }
  return '••••';
}

/// Model pengajuan verifikasi seller lokal (`seller_verification_requests`).
class SellerVerificationRequest {
  const SellerVerificationRequest({
    required this.userId,
    required this.storeName,
    required this.fullNameOnId,
    required this.maskedNik,
    required this.phone,
    required this.city,
    required this.address,
    this.idCardImagePath,
    this.selfieImagePath,
    required this.status,
    this.reviewNote,
    required this.submittedAt,
    required this.updatedAt,
  });

  final String userId;
  final String storeName;
  final String fullNameOnId;
  final String maskedNik;
  final String phone;
  final String city;
  final String address;
  final String? idCardImagePath;
  final String? selfieImagePath;
  final SellerVerificationStatus status;
  final String? reviewNote;
  final DateTime submittedAt;
  final DateTime updatedAt;

  bool get hasIdCardPath =>
      idCardImagePath != null && idCardImagePath!.trim().isNotEmpty;

  bool get hasSelfiePath =>
      selfieImagePath != null && selfieImagePath!.trim().isNotEmpty;

  String get formattedSubmittedAt {
    final dt = submittedAt.toLocal();
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year}, $hour:$minute';
  }

  factory SellerVerificationRequest.fromMap(Map<String, dynamic> map) {
    final rawSubmitted = map['submitted_at']?.toString() ?? '';
    final rawUpdated = map['updated_at']?.toString() ?? '';
    return SellerVerificationRequest(
      userId: (map['user_id'] ?? '').toString(),
      storeName: (map['store_name'] ?? '').toString(),
      fullNameOnId: (map['full_name_on_id'] ?? '').toString(),
      maskedNik: (map['masked_nik'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      city: (map['city'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      idCardImagePath: map['id_card_image_path']?.toString(),
      selfieImagePath: map['selfie_image_path']?.toString(),
      status: SellerVerificationStatus.fromString(map['status']?.toString()),
      reviewNote: map['review_note']?.toString(),
      submittedAt: DateTime.tryParse(rawSubmitted) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(rawUpdated) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'user_id': userId,
      'store_name': storeName,
      'full_name_on_id': fullNameOnId,
      'masked_nik': maskedNik,
      'phone': phone,
      'city': city,
      'address': address,
      'id_card_image_path': idCardImagePath,
      'selfie_image_path': selfieImagePath,
      'status': status.value,
      'review_note': reviewNote,
      'submitted_at': submittedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  SellerVerificationRequest copyWith({
    String? userId,
    String? storeName,
    String? fullNameOnId,
    String? maskedNik,
    String? phone,
    String? city,
    String? address,
    String? idCardImagePath,
    String? selfieImagePath,
    SellerVerificationStatus? status,
    String? reviewNote,
    DateTime? submittedAt,
    DateTime? updatedAt,
  }) {
    return SellerVerificationRequest(
      userId: userId ?? this.userId,
      storeName: storeName ?? this.storeName,
      fullNameOnId: fullNameOnId ?? this.fullNameOnId,
      maskedNik: maskedNik ?? this.maskedNik,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      address: address ?? this.address,
      idCardImagePath: idCardImagePath ?? this.idCardImagePath,
      selfieImagePath: selfieImagePath ?? this.selfieImagePath,
      status: status ?? this.status,
      reviewNote: reviewNote ?? this.reviewNote,
      submittedAt: submittedAt ?? this.submittedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
