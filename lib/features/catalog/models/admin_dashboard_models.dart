import 'product_model.dart';

/// Daftar status produk resmi sesuai skema tabel `public.products`.
const List<String> catalogProductStatuses = <String>[
  'active',
  'sold',
  'inactive',
];

/// Ringkasan 4 metrik utama pada Tab Dasbor Analitik Admin (T15).
class AdminDashboardStats {
  const AdminDashboardStats({
    this.totalUsers = 0,
    this.totalActiveProducts = 0,
    this.totalTransactions = 0,
    this.platformRevenue = 0,
    this.totalServiceFee = 0,
  });

  final int totalUsers;
  final int totalActiveProducts;
  final int totalTransactions;
  final int platformRevenue;
  final int totalServiceFee;

  String get formattedRevenue => formatRupiah(platformRevenue);

  AdminDashboardStats copyWith({
    int? totalUsers,
    int? totalActiveProducts,
    int? totalTransactions,
    int? platformRevenue,
    int? totalServiceFee,
  }) {
    return AdminDashboardStats(
      totalUsers: totalUsers ?? this.totalUsers,
      totalActiveProducts: totalActiveProducts ?? this.totalActiveProducts,
      totalTransactions: totalTransactions ?? this.totalTransactions,
      platformRevenue: platformRevenue ?? this.platformRevenue,
      totalServiceFee: totalServiceFee ?? this.totalServiceFee,
    );
  }
}

/// Model ringkas transaksi terbaru untuk Dasbor Analitik Admin (T15).
class AdminRecentOrder {
  const AdminRecentOrder({
    required this.id,
    required this.invoiceCode,
    required this.totalAmount,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String invoiceCode;
  final int totalAmount;
  final String status;
  final DateTime? createdAt;

  String get formattedTotal => formatRupiah(totalAmount);

  factory AdminRecentOrder.fromJson(Map<String, dynamic> json) {
    return AdminRecentOrder(
      id: json['id']?.toString() ?? '',
      invoiceCode: json['invoice_code']?.toString() ?? '-',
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

/// Gabungan statistik dan daftar transaksi terbaru untuk Tab Dasbor Analitik.
class AdminDashboardData {
  const AdminDashboardData({
    required this.stats,
    required this.recentOrders,
  });

  final AdminDashboardStats stats;
  final List<AdminRecentOrder> recentOrders;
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
