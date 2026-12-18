/// Formats an integer amount in Indonesian Rupiah format, e.g. `Rp 5.500.000`.
String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final reverseIndex = digits.length - i;
    if (i > 0 && reverseIndex % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}

/// Status of a price negotiation offer stored in `public.chats.offer_status`.
enum OfferStatus {
  pending('pending', 'Menunggu'),
  accepted('accepted', 'Disetujui'),
  rejected('rejected', 'Ditolak');

  const OfferStatus(this.value, this.label);

  final String value;
  final String label;

  static OfferStatus? fromString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final status in OfferStatus.values) {
      if (status.value == raw.toLowerCase()) {
        return status;
      }
    }
    return null;
  }
}

/// Product summary displayed at the top of Screen 7 (Chat & Tawaran Nego).
class ChatProductSummary {
  const ChatProductSummary({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.price,
    required this.condition,
    required this.city,
    this.isNegotiable = true,
    this.imageUrl,
    this.status = 'active',
    this.sellerName,
  });

  final String id;
  final String sellerId;
  final String title;
  final int price;
  final String condition;
  final String city;
  final bool isNegotiable;
  final String? imageUrl;
  final String status;
  final String? sellerName;

  bool get isSold => status.toLowerCase() != 'active';

  factory ChatProductSummary.fromMap(Map<String, dynamic> map) {
    String? sellerName;
    final profileData = map['profiles'];
    if (profileData is Map<String, dynamic>) {
      sellerName = profileData['full_name'] as String?;
    }
    final parsedStock =
        map.containsKey('stock') && map['stock'] != null
            ? _parseInt(map['stock'])
            : 1;
    final rawStatus = map['status']?.toString().toLowerCase() ?? 'active';
    final effectiveStatus =
        (parsedStock <= 0 && rawStatus == 'active') ? 'sold' : rawStatus;

    return ChatProductSummary(
      id: map['id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Produk Preloved',
      price: _parseInt(map['price']),
      condition: map['condition']?.toString() ?? 'Baik',
      city: map['city']?.toString() ?? '-',
      isNegotiable: map['is_negotiable'] as bool? ?? false,
      imageUrl: map['image_url'] as String?,
      status: effectiveStatus,
      sellerName: sellerName ?? map['seller_name'] as String?,
    );
  }

  ChatProductSummary copyWith({
    String? id,
    String? sellerId,
    String? title,
    int? price,
    String? condition,
    String? city,
    bool? isNegotiable,
    String? imageUrl,
    String? status,
    String? sellerName,
  }) {
    return ChatProductSummary(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      title: title ?? this.title,
      price: price ?? this.price,
      condition: condition ?? this.condition,
      city: city ?? this.city,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      imageUrl: imageUrl ?? this.imageUrl,
      status: status ?? this.status,
      sellerName: sellerName ?? this.sellerName,
    );
  }
}

/// A chat message or negotiation offer row from Supabase `public.chats`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.productId,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.createdAt,
    this.offerPrice,
    this.offerStatus,
  });

  final String id;
  final String productId;
  final String senderId;
  final String receiverId;
  final String message;
  final int? offerPrice;
  final OfferStatus? offerStatus;
  final DateTime createdAt;

  bool get isOffer => offerPrice != null;
  bool get isPendingOffer => isOffer && offerStatus == OfferStatus.pending;
  bool get isAcceptedOffer => isOffer && offerStatus == OfferStatus.accepted;
  bool get isRejectedOffer => isOffer && offerStatus == OfferStatus.rejected;

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    DateTime parsedCreatedAt;
    if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final rawOfferPrice = map['offer_price'];

    return ChatMessage(
      id: map['id']?.toString() ?? '',
      productId: map['product_id']?.toString() ?? '',
      senderId: map['sender_id']?.toString() ?? '',
      receiverId: map['receiver_id']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      offerPrice: rawOfferPrice == null ? null : _parseInt(rawOfferPrice),
      offerStatus: OfferStatus.fromString(map['offer_status']?.toString()),
      createdAt: parsedCreatedAt.toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'message': message,
      'offer_price': offerPrice,
      'offer_status': offerStatus?.value,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  ChatMessage copyWith({
    String? id,
    String? productId,
    String? senderId,
    String? receiverId,
    String? message,
    int? offerPrice,
    OfferStatus? offerStatus,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      message: message ?? this.message,
      offerPrice: offerPrice ?? this.offerPrice,
      offerStatus: offerStatus ?? this.offerStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// Summary of an active chat/negotiation thread for the Chat inbox list.
class ChatThreadSummary {
  const ChatThreadSummary({
    required this.productId,
    required this.counterpartId,
    required this.counterpartName,
    required this.productTitle,
    required this.productPrice,
    required this.sellerId,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.isLastSenderMe,
    this.productImageUrl,
    this.lastOfferPrice,
    this.lastOfferStatus,
  });

  final String productId;
  final String counterpartId;
  final String counterpartName;
  final String productTitle;
  final int productPrice;
  final String sellerId;
  final String lastMessage;
  final DateTime lastMessageAt;
  final bool isLastSenderMe;
  final String? productImageUrl;
  final int? lastOfferPrice;
  final OfferStatus? lastOfferStatus;
}
