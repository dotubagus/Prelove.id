import 'product_model.dart';

/// Daftar status produk resmi sesuai skema tabel `public.products`.
const List<String> catalogProductStatuses = <String>[
  'active',
  'sold',
  'inactive',
];

/// Ringkasan metrik utama pada Tab Dasbor Utama Admin (T15).
class AdminDashboardStats {
  const AdminDashboardStats({
    this.totalUsers = 0,
    this.totalActiveProducts = 0,
    this.todayTransactions = 0,
    this.totalTransactions = 0,
    this.platformRevenue = 0,
    this.totalServiceFee = 0,
    this.totalTaxAmount = 0,
    this.totalGrossVolume = 0,
  });

  final int totalUsers;
  final int totalActiveProducts;
  final int todayTransactions;
  final int totalTransactions;

  /// Pendapatan platform = total biaya layanan + total PPN 11%.
  final int platformRevenue;
  final int totalServiceFee;
  final int totalTaxAmount;
  final int totalGrossVolume;

  String get formattedRevenue => formatRupiah(platformRevenue);
  String get formattedServiceFee => formatRupiah(totalServiceFee);
  String get formattedTaxAmount => formatRupiah(totalTaxAmount);
  String get formattedGrossVolume => formatRupiah(totalGrossVolume);

  AdminDashboardStats copyWith({
    int? totalUsers,
    int? totalActiveProducts,
    int? todayTransactions,
    int? totalTransactions,
    int? platformRevenue,
    int? totalServiceFee,
    int? totalTaxAmount,
    int? totalGrossVolume,
  }) {
    return AdminDashboardStats(
      totalUsers: totalUsers ?? this.totalUsers,
      totalActiveProducts: totalActiveProducts ?? this.totalActiveProducts,
      todayTransactions: todayTransactions ?? this.todayTransactions,
      totalTransactions: totalTransactions ?? this.totalTransactions,
      platformRevenue: platformRevenue ?? this.platformRevenue,
      totalServiceFee: totalServiceFee ?? this.totalServiceFee,
      totalTaxAmount: totalTaxAmount ?? this.totalTaxAmount,
      totalGrossVolume: totalGrossVolume ?? this.totalGrossVolume,
    );
  }
}

/// Titik tren transaksi & pendapatan harian untuk grafik Dasbor Utama.
class AdminDailyTrend {
  const AdminDailyTrend({
    required this.dateKey,
    required this.transactionCount,
    required this.platformRevenue,
  });

  final String dateKey;
  final int transactionCount;
  final int platformRevenue;
}

/// Model ringkas transaksi terbaru untuk Dasbor Analitik Admin (T15).
class AdminRecentOrder {
  const AdminRecentOrder({
    required this.id,
    required this.invoiceCode,
    required this.totalAmount,
    required this.status,
    this.buyerName,
    this.createdAt,
  });

  final String id;
  final String invoiceCode;
  final int totalAmount;
  final String status;
  final String? buyerName;
  final DateTime? createdAt;

  String get formattedTotal => formatRupiah(totalAmount);

  factory AdminRecentOrder.fromJson(Map<String, dynamic> json) {
    final buyerMap = json['buyer'] is Map
        ? Map<String, dynamic>.from(json['buyer'] as Map)
        : null;
    return AdminRecentOrder(
      id: json['id']?.toString() ?? '',
      invoiceCode: json['invoice_code']?.toString() ?? '-',
      totalAmount: (json['total_amount'] is num)
          ? (json['total_amount'] as num).toInt()
          : 0,
      status: json['status']?.toString() ?? 'pending',
      buyerName: buyerMap?['full_name']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

/// Entri pendapatan platform (biaya layanan + PPN) per transaksi jual beli.
class AdminPlatformFinanceEntry {
  const AdminPlatformFinanceEntry({
    required this.orderId,
    required this.invoiceCode,
    required this.buyerName,
    required this.sellerName,
    required this.subtotal,
    required this.serviceFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.status,
    this.createdAt,
  });

  final String orderId;
  final String invoiceCode;
  final String buyerName;
  final String sellerName;
  final int subtotal;
  final int serviceFee;
  final int taxAmount;
  final int totalAmount;
  final String status;
  final DateTime? createdAt;

  int get platformEarning => serviceFee + taxAmount;

  factory AdminPlatformFinanceEntry.fromJson(Map<String, dynamic> json) {
    final buyerMap = json['buyer'] is Map
        ? Map<String, dynamic>.from(json['buyer'] as Map)
        : null;
    final sellerMap = json['seller'] is Map
        ? Map<String, dynamic>.from(json['seller'] as Map)
        : null;

    return AdminPlatformFinanceEntry(
      orderId: json['id']?.toString() ?? '',
      invoiceCode: json['invoice_code']?.toString() ?? '-',
      buyerName: buyerMap?['full_name']?.toString() ?? 'Pembeli',
      sellerName: sellerMap?['full_name']?.toString() ?? 'Penjual',
      subtotal:
          (json['subtotal'] is num) ? (json['subtotal'] as num).toInt() : 0,
      serviceFee: (json['service_fee'] is num)
          ? (json['service_fee'] as num).toInt()
          : 0,
      taxAmount:
          (json['tax_amount'] is num) ? (json['tax_amount'] as num).toInt() : 0,
      totalAmount: (json['total_amount'] is num)
          ? (json['total_amount'] as num).toInt()
          : 0,
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

/// Data pengguna & status verifikasi/blokir untuk Tab Kelola User & Verifikasi Seller.
class AdminUserRecord {
  final String sellerVerificationStatus;
  final String? sellerStoreName;
  final String? sellerNpwpNik;
  final String? sellerKtpUrl;
  final String? sellerSelfieUrl;
  final DateTime? createdAt;

  const AdminUserRecord({
    required this.id,
    required this.fullName,
    this.username,
    this.phone,
    this.city,
    this.role = 'user',
    this.isVerified = false,
    this.isBlocked = false,
    this.sellerVerificationStatus = 'none',
    this.sellerStoreName,
    this.sellerNpwpNik,
    this.sellerKtpUrl,
    this.sellerSelfieUrl,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String? username;
  final String? phone;
  final String? city;
  final String role;
  final bool isVerified;
  final bool isBlocked;

  bool get isPendingVerification =>
      role == 'user' &&
      !isBlocked &&
      sellerVerificationStatus.toLowerCase() == 'pending';

  factory AdminUserRecord.fromJson(Map<String, dynamic> json) {
    return AdminUserRecord(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Pengguna',
      username: json['username']?.toString(),
      phone: json['phone']?.toString(),
      city: json['city']?.toString(),
      role: json['role']?.toString() ?? 'user',
      isVerified: json['is_verified'] == true,
      isBlocked: json['is_blocked'] == true,
      sellerVerificationStatus:
          json['seller_verification_status']?.toString() ?? 'none',
      sellerStoreName: json['seller_store_name']?.toString(),
      sellerNpwpNik: json['seller_npwp_nik']?.toString(),
      sellerKtpUrl: json['seller_ktp_url']?.toString(),
      sellerSelfieUrl: json['seller_selfie_url']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  AdminUserRecord copyWith({
    String? role,
    bool? isVerified,
    bool? isBlocked,
    String? sellerVerificationStatus,
  }) {
    return AdminUserRecord(
      id: id,
      fullName: fullName,
      username: username,
      phone: phone,
      city: city,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      isBlocked: isBlocked ?? this.isBlocked,
      sellerVerificationStatus:
          sellerVerificationStatus ?? this.sellerVerificationStatus,
      sellerStoreName: sellerStoreName,
      sellerNpwpNik: sellerNpwpNik,
      sellerKtpUrl: sellerKtpUrl,
      sellerSelfieUrl: sellerSelfieUrl,
      createdAt: createdAt,
    );
  }
}

/// Gabungan statistik, tren harian, transaksi terbaru, dan keuangan platform.
class AdminDashboardData {
  const AdminDashboardData({
    required this.stats,
    required this.recentOrders,
    this.dailyTrends = const <AdminDailyTrend>[],
    this.financeEntries = const <AdminPlatformFinanceEntry>[],
  });

  final AdminDashboardStats stats;
  final List<AdminRecentOrder> recentOrders;
  final List<AdminDailyTrend> dailyTrends;
  final List<AdminPlatformFinanceEntry> financeEntries;
}

/// Mengubah kode status produk menjadi label bahasa Indonesia.
String formatProductStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return 'Aktif';
    case 'sold':
      return 'Terjual';
    case 'inactive':
      return 'Nonaktif';
    default:
      return status;
  }
}

/// Mengubah kode status pesanan menjadi label bahasa Indonesia.
String formatOrderStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'Menunggu';
    case 'packed':
      return 'Dikemas';
    case 'shipped':
      return 'Dikirim';
    case 'completed':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}
