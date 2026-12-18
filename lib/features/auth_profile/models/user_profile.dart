/// Model representing a row in `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    this.email,
    this.username,
    this.phone,
    this.address,
    this.city,
    this.avatarUrl,
    this.role = 'user',
    this.isVerified = false,
    this.isBlocked = false,
    this.sellerVerificationStatus = 'none',
  });

  final String id;
  final String fullName;
  final String? email;
  final String? username;
  final String? phone;
  final String? address;
  final String? city;
  final String? avatarUrl;
  final String role;
  final bool isVerified;
  final bool isBlocked;
  final String sellerVerificationStatus;

  bool get isSellerOrAdmin => role == 'seller' || role == 'admin';
  bool get isAdmin => role == 'admin';

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    String? email,
  }) {
    return UserProfile(
      id: map['id'] as String? ?? '',
      fullName: map['full_name'] as String? ?? '',
      email: email,
      username: map['username'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      city: map['city'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      role: map['role'] as String? ?? 'user',
      isVerified: map['is_verified'] as bool? ?? false,
      isBlocked: map['is_blocked'] as bool? ?? false,
      sellerVerificationStatus:
          map['seller_verification_status'] as String? ?? 'none',
    );
  }

  UserProfile copyWith({
    String? fullName,
    String? username,
    String? phone,
    String? address,
    String? city,
    String? avatarUrl,
    String? role,
    bool? isVerified,
    bool? isBlocked,
    String? sellerVerificationStatus,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city ?? this.city,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      isBlocked: isBlocked ?? this.isBlocked,
      sellerVerificationStatus:
          sellerVerificationStatus ?? this.sellerVerificationStatus,
    );
  }
}
