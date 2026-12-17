/// 6 kategori resmi Prelove.id selaras dengan fitur katalog.
const List<String> sellerProductCategories = <String>[
  'Pakaian Pria',
  'Pakaian Wanita',
  'Sneaker & Sepatu',
  'Tas & Dompet',
  'Jaket & Outer',
  'Aksesoris',
];

/// Pilihan kondisi produk sesuai constraint/konvensi tabel `public.products`.
const List<String> sellerProductConditions = <String>[
  'Baru',
  'Like New',
  'Baik',
];

/// Menormalisasi nilai kategori lama/alias ke label resmi dropdown.
String normalizeSellerCategory(String? raw) {
  final value = raw?.trim().toLowerCase() ?? '';
  switch (value) {
    case 'pria':
    case 'pakaian_pria':
    case 'pakaian-pria':
    case 'pakaian pria':
      return 'Pakaian Pria';
    case 'wanita':
    case 'pakaian_wanita':
    case 'pakaian-wanita':
    case 'pakaian wanita':
      return 'Pakaian Wanita';
    case 'sepatu':
    case 'sneaker & sepatu':
    case 'sneaker_sepatu':
    case 'sneaker-sepatu':
      return 'Sneaker & Sepatu';
    case 'tas':
    case 'tas & dompet':
    case 'tas_dompet':
    case 'tas-dompet':
      return 'Tas & Dompet';
    case 'jaket':
    case 'jaket & outer':
    case 'jaket_outer':
    case 'jaket-outer':
      return 'Jaket & Outer';
    case 'aksesoris':
      return 'Aksesoris';
    default:
      if (raw != null && sellerProductCategories.contains(raw.trim())) {
        return raw.trim();
      }
      return sellerProductCategories.first;
  }
}

/// Menormalisasi kondisi produk ke daftar resmi (`Baru`, `Like New`, `Baik`).
String normalizeSellerCondition(String? raw) {
  final value = raw?.trim().toLowerCase() ?? '';
  switch (value) {
    case 'baru':
      return 'Baru';
    case 'like new':
    case 'like_new':
      return 'Like New';
    case 'baik':
      return 'Baik';
    default:
      return 'Like New';
  }
}

/// Model draft produk lokal sesuai PERSIS dengan kolom tabel SQLite `product_drafts`
/// pada `lib/core/local_db_helper.dart`.
class ProductDraft {
  const ProductDraft({
    this.id,
    required this.title,
    this.description,
    required this.category,
    required this.condition,
    required this.price,
    this.isNegotiable = false,
    required this.city,
    this.localImagePath,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String? description;
  final String category;
  final String condition;
  final int price;
  final bool isNegotiable;
  final String city;
  final String? localImagePath;
  final DateTime createdAt;

  bool get hasLocalImage =>
      localImagePath != null && localImagePath!.trim().isNotEmpty;

  String get formattedPrice {
    final digits = price.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp $buffer';
  }

  factory ProductDraft.fromMap(Map<String, dynamic> map) {
    final rawNeg = map['is_negotiable'];
    final isNego = rawNeg == true || rawNeg == 1 || rawNeg == '1';
    return ProductDraft(
      id: map['id'] is num ? (map['id'] as num).toInt() : null,
      title: (map['title'] ?? '').toString(),
      description: map['description']?.toString(),
      category: (map['category'] ?? sellerProductCategories.first).toString(),
      condition: (map['condition'] ?? 'Like New').toString(),
      price: map['price'] is num
          ? (map['price'] as num).toInt()
          : int.tryParse((map['price'] ?? '0').toString()) ?? 0,
      isNegotiable: isNego,
      city: (map['city'] ?? '').toString(),
      localImagePath: map['local_image_path']?.toString(),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  /// Menghasilkan map PERSIS sesuai kolom tabel `product_drafts` di SQLite.
  Map<String, dynamic> toSqliteMap({bool includeId = false}) {
    return <String, dynamic>{
      if (includeId && id != null) 'id': id,
      'title': title,
      'description': description,
      'category': category,
      'condition': condition,
      'price': price,
      'is_negotiable': isNegotiable ? 1 : 0,
      'city': city,
      'local_image_path': localImagePath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ProductDraft copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    String? condition,
    int? price,
    bool? isNegotiable,
    String? city,
    String? localImagePath,
    DateTime? createdAt,
  }) {
    return ProductDraft(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      price: price ?? this.price,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      city: city ?? this.city,
      localImagePath: localImagePath ?? this.localImagePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
