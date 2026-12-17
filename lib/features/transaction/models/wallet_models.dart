/// Direction of a wallet balance mutation.
enum WalletMutationType {
  credit('credit', 'Masuk'),
  debit('debit', 'Keluar');

  const WalletMutationType(this.value, this.label);

  final String value;
  final String label;

  static WalletMutationType fromString(String? raw) {
    if (raw?.toLowerCase() == 'debit') return WalletMutationType.debit;
    return WalletMutationType.credit;
  }
}

/// Business category of a wallet mutation entry.
enum WalletMutationCategory {
  salesIncome('sales_income', 'Penjualan Selesai'),
  escrowPending('escrow_pending', 'Dana Tertahan'),
  purchasePayment('purchase_payment', 'Pembelian Produk'),
  topUp('top_up', 'Top-Up Saldo'),
  withdrawal('withdrawal', 'Tarik Saldo');

  const WalletMutationCategory(this.value, this.label);

  final String value;
  final String label;

  static WalletMutationCategory fromString(String? raw) {
    for (final cat in WalletMutationCategory.values) {
      if (cat.value == raw?.toLowerCase()) return cat;
    }
    return WalletMutationCategory.topUp;
  }
}

/// Filter options for the mutation history list on Screen 13.
enum WalletMutationFilter {
  all('Semua', null),
  credit('Masuk', WalletMutationType.credit),
  debit('Keluar', WalletMutationType.debit);

  const WalletMutationFilter(this.label, this.type);

  final String label;
  final WalletMutationType? type;

  bool matches(WalletMutation mutation) {
    if (type == null) return true;
    return mutation.type == type;
  }
}

/// A single incoming or outgoing balance mutation entry.
class WalletMutation {
  const WalletMutation({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.referenceCode,
    required this.amount,
    required this.type,
    required this.category,
    required this.statusLabel,
    required this.createdAt,
    this.isPending = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String referenceCode;
  final int amount;
  final WalletMutationType type;
  final WalletMutationCategory category;
  final String statusLabel;
  final DateTime createdAt;
  final bool isPending;

  bool get isCredit => type == WalletMutationType.credit;
  bool get isDebit => type == WalletMutationType.debit;

  /// Maps a Supabase `public.orders` row into a [WalletMutation] for [currentUserId].
  ///
  /// Returns `null` if the order is cancelled or does not produce a mutation.
  static WalletMutation? fromOrderMap(
    Map<String, dynamic> map, {
    required String currentUserId,
  }) {
    final status = (map['status']?.toString() ?? 'pending').toLowerCase();
    if (status == 'cancelled') return null;

    final id = map['id']?.toString() ?? '';
    final invoiceCode = map['invoice_code']?.toString() ?? '-';
    final buyerId = map['buyer_id']?.toString() ?? '';
    final sellerId = map['seller_id']?.toString() ?? '';
    final subtotal = _parseInt(map['subtotal']);
    final totalAmount = _parseInt(map['total_amount']);

    String productTitle = 'Produk Preloved';
    final rawProduct = map['products'];
    if (rawProduct is Map<String, dynamic>) {
      productTitle = rawProduct['title']?.toString() ?? productTitle;
    }

    final createdAt = _parseDateTime(map['created_at']);

    // Seller side: incoming revenue (completed -> active balance, packed/shipped -> escrow)
    if (sellerId == currentUserId) {
      if (status == 'completed') {
        return WalletMutation(
          id: 'order-sell-$id',
          title: 'Penjualan: $productTitle',
          subtitle: 'Dana penjualan telah masuk ke saldo aktif',
          referenceCode: invoiceCode,
          amount: subtotal > 0 ? subtotal : totalAmount,
          type: WalletMutationType.credit,
          category: WalletMutationCategory.salesIncome,
          statusLabel: 'Masuk Saldo',
          createdAt: createdAt,
          isPending: false,
        );
      }
      if (status == 'packed' || status == 'shipped') {
        return WalletMutation(
          id: 'order-escrow-$id',
          title: 'Escrow: $productTitle',
          subtitle: status == 'shipped'
              ? 'Menunggu pembeli menyelesaikan pesanan'
              : 'Pesanan sedang dikemas oleh penjual',
          referenceCode: invoiceCode,
          amount: subtotal > 0 ? subtotal : totalAmount,
          type: WalletMutationType.credit,
          category: WalletMutationCategory.escrowPending,
          statusLabel: 'Dana Tertahan',
          createdAt: createdAt,
          isPending: true,
        );
      }
      return null;
    }

    // Buyer side: outgoing purchase mutation
    if (buyerId == currentUserId) {
      final isPendingPayment = status == 'pending';
      return WalletMutation(
        id: 'order-buy-$id',
        title: 'Pembelian: $productTitle',
        subtitle: isPendingPayment
            ? 'Menunggu pembayaran pesanan'
            : 'Pembayaran transaksi pesanan',
        referenceCode: invoiceCode,
        amount: totalAmount > 0 ? totalAmount : subtotal,
        type: WalletMutationType.debit,
        category: WalletMutationCategory.purchasePayment,
        statusLabel: isPendingPayment ? 'Belum Bayar' : 'Terbayar',
        createdAt: createdAt,
        isPending: isPendingPayment,
      );
    }

    return null;
  }

  /// Parses a locally stored Top-Up or Withdrawal mutation row.
  factory WalletMutation.fromLocalMap(Map<String, dynamic> map) {
    return WalletMutation(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Mutasi Saldo',
      subtitle: map['subtitle']?.toString() ?? '',
      referenceCode: map['reference_code']?.toString() ?? '-',
      amount: _parseInt(map['amount']),
      type: WalletMutationType.fromString(map['type']?.toString()),
      category: WalletMutationCategory.fromString(map['category']?.toString()),
      statusLabel: map['status_label']?.toString() ?? 'Berhasil',
      createdAt: _parseDateTime(map['created_at']),
      isPending: (map['is_pending'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toLocalMap({required String userId}) {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'subtitle': subtitle,
      'reference_code': referenceCode,
      'amount': amount,
      'type': type.value,
      'category': category.value,
      'status_label': statusLabel,
      'is_pending': isPending ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}

/// Aggregated wallet balance metrics and chronological mutation ledger.
class WalletSummary {
  const WalletSummary({
    required this.activeBalance,
    required this.pendingBalance,
    required this.totalCredit,
    required this.totalDebit,
    required this.mutations,
  });

  static const WalletSummary empty = WalletSummary(
    activeBalance: 0,
    pendingBalance: 0,
    totalCredit: 0,
    totalDebit: 0,
    mutations: [],
  );

  /// Withdrawable active wallet balance (completed sales + top-ups - withdrawals).
  final int activeBalance;

  /// Escrow balance from seller orders currently packed or shipped.
  final int pendingBalance;

  /// Total settled incoming mutations (`salesIncome` + `topUp`).
  final int totalCredit;

  /// Total outgoing mutations (`purchasePayment` + `withdrawal`).
  final int totalDebit;

  /// All mutations sorted newest first.
  final List<WalletMutation> mutations;

  factory WalletSummary.fromMutations(List<WalletMutation> rawMutations) {
    final sorted = List<WalletMutation>.from(rawMutations)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    var salesAndTopUp = 0;
    var withdrawals = 0;
    var pendingEscrow = 0;
    var totalCredit = 0;
    var totalDebit = 0;

    for (final m in sorted) {
      switch (m.category) {
        case WalletMutationCategory.salesIncome:
        case WalletMutationCategory.topUp:
          salesAndTopUp += m.amount;
          totalCredit += m.amount;
        case WalletMutationCategory.escrowPending:
          pendingEscrow += m.amount;
        case WalletMutationCategory.withdrawal:
          withdrawals += m.amount;
          totalDebit += m.amount;
        case WalletMutationCategory.purchasePayment:
          totalDebit += m.amount;
      }
    }

    final rawActive = salesAndTopUp - withdrawals;

    return WalletSummary(
      activeBalance: rawActive > 0 ? rawActive : 0,
      pendingBalance: pendingEscrow,
      totalCredit: totalCredit,
      totalDebit: totalDebit,
      mutations: List<WalletMutation>.unmodifiable(sorted),
    );
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime _parseDateTime(dynamic raw) {
  if (raw is DateTime) return raw.toLocal();
  if (raw is String) {
    return (DateTime.tryParse(raw) ?? DateTime.now()).toLocal();
  }
  return DateTime.now();
}
