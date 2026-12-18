import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';
import '../models/chat_models.dart';

/// User-friendly failure for chat & price negotiation operations.
class ChatFailure implements Exception {
  const ChatFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository handling Supabase `chats` (and product/profile lookup) for T07.
class ChatRepository {
  ChatRepository({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (!EnvConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Currently authenticated user's UUID from Supabase Auth.
  String? get currentUserId => _client?.auth.currentUser?.id;

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const ChatFailure(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan --dart-define.',
      );
    }
    return client;
  }

  String _requireCurrentUserId(SupabaseClient client) {
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const ChatFailure(
        'Sesi login tidak ditemukan. Silakan masuk kembali terlebih dahulu.',
      );
    }
    return userId;
  }

  /// Fetches product summary from `public.products` to display above chat.
  Future<ChatProductSummary?> fetchProductSummary(String productId) async {
    final client = _requireClient();
    try {
      final data = await client
          .from('products')
          .select(
            'id, seller_id, title, price, condition, city, '
            'is_negotiable, image_url, stock, status, profiles(full_name)',
          )
          .eq('id', productId)
          .maybeSingle();

      if (data == null) return null;
      return ChatProductSummary.fromMap(Map<String, dynamic>.from(data));
    } catch (e) {
      throw _mapError(e, fallback: 'Gagal memuat ringkasan produk.');
    }
  }

  /// Fetches counterpart display name from `public.profiles`.
  Future<String?> fetchUserDisplayName(String userId) async {
    final client = _requireClient();
    try {
      final data = await client
          .from('profiles')
          .select('full_name')
          .eq('id', userId)
          .maybeSingle();

      return data?['full_name'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Returns the latest accepted negotiation `offer_price` for [productId]
  /// specifically for the currently logged-in user, or `null` if none.
  Future<int?> fetchAcceptedOfferPriceForProduct(String productId) async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || userId.isEmpty) return null;

    try {
      final row = await client
          .from('chats')
          .select('offer_price, created_at')
          .eq('product_id', productId)
          .eq('offer_status', 'accepted')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .not('offer_price', 'is', null)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (row == null) return null;

      final offerDt = DateTime.tryParse(row['created_at']?.toString() ?? '');
      if (offerDt != null) {
        try {
          final cancelledOrder = await client
              .from('orders')
              .select('created_at')
              .eq('buyer_id', userId)
              .eq('product_id', productId)
              .eq('status', 'cancelled')
              .order('created_at', ascending: false)
              .limit(1)
              .maybeSingle();
          final cancelledDt = DateTime.tryParse(
            cancelledOrder?['created_at']?.toString() ?? '',
          );
          if (cancelledDt != null && !offerDt.isAfter(cancelledDt)) {
            return null;
          }
        } catch (_) {}
      }

      final raw = row['offer_price'];
      if (raw is num && raw > 0) return raw.toInt();
      if (raw is String) {
        final parsed = int.tryParse(raw);
        if (parsed != null && parsed > 0) return parsed;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Fetches all chat threads involving the current user (as buyer or seller),
  /// grouped by `(product_id, counterpart_id)` ordered by latest message.
  Future<List<ChatThreadSummary>> fetchChatThreads() async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final rawRows = await client
          .from('chats')
          .select()
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .order('created_at', ascending: false);

      final rows = (rawRows as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (rows.isEmpty) return const [];

      final latestByKey = <String, Map<String, dynamic>>{};
      final productIds = <String>{};
      final counterpartIds = <String>{};

      for (final row in rows) {
        final productId = row['product_id'] as String? ?? '';
        final senderId = row['sender_id'] as String? ?? '';
        final receiverId = row['receiver_id'] as String? ?? '';
        if (productId.isEmpty || senderId.isEmpty || receiverId.isEmpty) {
          continue;
        }
        final counterpartId = senderId == userId ? receiverId : senderId;
        final key = '$productId::$counterpartId';
        if (!latestByKey.containsKey(key)) {
          latestByKey[key] = row;
          productIds.add(productId);
          counterpartIds.add(counterpartId);
        }
      }

      if (latestByKey.isEmpty) return const [];

      final productMap = <String, Map<String, dynamic>>{};
      if (productIds.isNotEmpty) {
        final prodRows = await client
            .from('products')
            .select('id, seller_id, title, price, image_url')
            .inFilter('id', productIds.toList());
        for (final row in prodRows as List<dynamic>) {
          final map = Map<String, dynamic>.from(row);
          final id = map['id'] as String? ?? '';
          if (id.isNotEmpty) productMap[id] = map;
        }
      }

      final profileMap = <String, String>{};
      if (counterpartIds.isNotEmpty) {
        final profRows = await client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', counterpartIds.toList());
        for (final row in profRows as List<dynamic>) {
          final map = Map<String, dynamic>.from(row);
          final id = map['id'] as String? ?? '';
          final name = map['full_name'] as String? ?? '';
          if (id.isNotEmpty && name.isNotEmpty) {
            profileMap[id] = name;
          }
        }
      }

      final threads = <ChatThreadSummary>[];
      for (final entry in latestByKey.entries) {
        final row = entry.value;
        final productId = row['product_id'] as String? ?? '';
        final senderId = row['sender_id'] as String? ?? '';
        final receiverId = row['receiver_id'] as String? ?? '';
        final counterpartId = senderId == userId ? receiverId : senderId;
        final product = productMap[productId];
        final createdAt =
            DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now();
        final offerRaw = row['offer_price'];
        final offerPrice =
            offerRaw is num ? offerRaw.toInt() : int.tryParse('$offerRaw');

        threads.add(
          ChatThreadSummary(
            productId: productId,
            counterpartId: counterpartId,
            counterpartName: profileMap[counterpartId] ?? 'Pengguna Prelove',
            productTitle: (product?['title'] as String?) ?? 'Produk Preloved',
            productPrice: (product?['price'] as num?)?.toInt() ?? 0,
            sellerId: (product?['seller_id'] as String?) ?? '',
            productImageUrl: product?['image_url'] as String?,
            lastMessage: (row['message'] as String?) ?? '',
            lastOfferPrice: offerPrice,
            lastOfferStatus:
                OfferStatus.fromString(row['offer_status'] as String?),
            lastMessageAt: createdAt,
            isLastSenderMe: senderId == userId,
          ),
        );
      }

      return threads;
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memuat daftar chat. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Fetches chat & negotiation messages for [productId] between current user
  /// and [counterpartId], ordered chronologically.
  Future<List<ChatMessage>> fetchMessages({
    required String productId,
    required String counterpartId,
  }) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    try {
      final rows = await client
          .from('chats')
          .select()
          .eq('product_id', productId)
          .or(
            'and(sender_id.eq.$userId,receiver_id.eq.$counterpartId),'
            'and(sender_id.eq.$counterpartId,receiver_id.eq.$userId)',
          )
          .order('created_at', ascending: true);

      return (rows as List<dynamic>)
          .map((item) => ChatMessage.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memuat percakapan. Periksa koneksi Anda lalu coba lagi.',
      );
    }
  }

  /// Sends a regular text chat message into `public.chats`.
  Future<ChatMessage> sendMessage({
    required String productId,
    required String receiverId,
    required String message,
  }) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);
    final trimmed = message.trim();

    if (trimmed.isEmpty) {
      throw const ChatFailure('Pesan tidak boleh kosong.');
    }

    try {
      final inserted = await client
          .from('chats')
          .insert({
            'product_id': productId,
            'sender_id': userId,
            'receiver_id': receiverId,
            'message': trimmed,
          })
          .select()
          .single();

      return ChatMessage.fromMap(Map<String, dynamic>.from(inserted));
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal mengirim pesan. Silakan coba lagi.',
      );
    }
  }

  /// Sends a price negotiation offer row into `public.chats` with status `pending`.
  Future<ChatMessage> sendNegotiationOffer({
    required String productId,
    required String receiverId,
    required int offerPrice,
    String? note,
  }) async {
    final client = _requireClient();
    final userId = _requireCurrentUserId(client);

    if (offerPrice <= 0) {
      throw const ChatFailure('Nominal tawaran harus lebih dari Rp 0.');
    }

    final trimmedNote = note?.trim() ?? '';
    final messageBody = trimmedNote.isNotEmpty
        ? trimmedNote
        : 'Mengajukan tawaran nego sebesar ${formatRupiah(offerPrice)}';

    try {
      final inserted = await client
          .from('chats')
          .insert({
            'product_id': productId,
            'sender_id': userId,
            'receiver_id': receiverId,
            'message': messageBody,
            'offer_price': offerPrice,
            'offer_status': OfferStatus.pending.value,
          })
          .select()
          .single();

      return ChatMessage.fromMap(Map<String, dynamic>.from(inserted));
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal mengirim tawaran nego. Silakan coba lagi.',
      );
    }
  }

  /// Updates `offer_status` (`accepted` or `rejected`) for an existing offer row.
  Future<ChatMessage> updateOfferStatus({
    required String chatId,
    required OfferStatus status,
  }) async {
    final client = _requireClient();
    _requireCurrentUserId(client);

    try {
      final updated = await client
          .from('chats')
          .update({'offer_status': status.value})
          .eq('id', chatId)
          .select()
          .single();

      return ChatMessage.fromMap(Map<String, dynamic>.from(updated));
    } catch (e) {
      throw _mapError(
        e,
        fallback: 'Gagal memperbarui status tawaran nego. Silakan coba lagi.',
      );
    }
  }

  /// Subscribes to realtime `public.chats` inserts and updates for [productId].
  RealtimeChannel? subscribeToProductChats({
    required String productId,
    required void Function(ChatMessage message) onInsert,
    required void Function(ChatMessage message) onUpdate,
  }) {
    final client = _client;
    if (client == null) return null;

    final channel = client.channel('chats_product_$productId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chats',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'product_id',
            value: productId,
          ),
          callback: (payload) {
            final record = payload.newRecord;
            if (record.isEmpty) return;
            onInsert(ChatMessage.fromMap(Map<String, dynamic>.from(record)));
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'chats',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'product_id',
            value: productId,
          ),
          callback: (payload) {
            final record = payload.newRecord;
            if (record.isEmpty) return;
            onUpdate(ChatMessage.fromMap(Map<String, dynamic>.from(record)));
          },
        )
        .subscribe();

    return channel;
  }

  /// Unsubscribes and removes a previously registered realtime channel.
  Future<void> unsubscribeChannel(RealtimeChannel? channel) async {
    final client = _client;
    if (client == null || channel == null) return;
    try {
      await client.removeChannel(channel);
    } catch (_) {
      // Ignore cleanup errors on dispose.
    }
  }

  ChatFailure _mapError(Object error, {required String fallback}) {
    if (error is ChatFailure) return error;
    if (error is SocketException) {
      return const ChatFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }
    if (error is TimeoutException) {
      return const ChatFailure(
        'Koneksi ke server habis waktu. Periksa internet Anda lalu coba lagi.',
      );
    }
    if (error is PostgrestException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('row-level security') ||
          lower.contains('permission denied') ||
          error.code == '42501') {
        return const ChatFailure(
          'Anda tidak memiliki izin untuk mengakses atau mengubah percakapan ini.',
        );
      }
      if (lower.contains('foreign key') || error.code == '23503') {
        return const ChatFailure(
          'Data produk atau pengguna tidak ditemukan di server.',
        );
      }
      return ChatFailure(fallback);
    }

    final lower = error.toString().toLowerCase();
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out')) {
      return const ChatFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }

    return ChatFailure(fallback);
  }
}
