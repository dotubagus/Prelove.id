import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_db_helper.dart';
import '../data/chat_notification_service.dart';
import '../data/chat_repository.dart';
import '../models/chat_models.dart';

/// State management for Screen 7 (Chat & Tawaran Nego Harga).
///
/// Follows unidirectional architecture:
/// `ChatNegoScreen -> ChatProvider -> ChatRepository + ChatNotificationService`.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    ChatRepository? repository,
    ChatNotificationService? notificationService,
  })  : _repository = repository ?? ChatRepository(),
        _notificationService =
            notificationService ?? ChatNotificationService();

  final ChatRepository _repository;
  final ChatNotificationService _notificationService;

  String? _productId;
  String? _counterpartId;
  String? _currentUserIdOverride;

  ChatProductSummary? _product;
  String? _counterpartName;
  final List<ChatMessage> _messages = [];
  final Set<String> _notifiedAcceptedOfferIds = {};

  bool _isLoading = false;
  bool _isSending = false;
  bool _isLoadingThreads = false;
  String? _updatingOfferId;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _threadsErrorMessage;
  final List<ChatThreadSummary> _threads = [];
  final Map<String, DateTime> _readThreadTimestamps = <String, DateTime>{};
  bool _hasLoadedReadStates = false;

  RealtimeChannel? _channel;
  bool _disposed = false;

  ChatProductSummary? get product => _product;
  String? get counterpartName => _counterpartName ?? _product?.sellerName;
  UnmodifiableListView<ChatMessage> get messages =>
      UnmodifiableListView<ChatMessage>(_messages);

  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isLoadingThreads => _isLoadingThreads;
  String? get updatingOfferId => _updatingOfferId;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get threadsErrorMessage => _threadsErrorMessage;
  UnmodifiableListView<ChatThreadSummary> get threads =>
      UnmodifiableListView(_threads);

  String _threadKey(String productId, String counterpartId) {
    final userId = _repository.currentUserId ?? '';
    return '$userId::$productId::$counterpartId';
  }

  Future<void> _ensureReadStatesLoaded() async {
    if (_hasLoadedReadStates || kIsWeb) return;
    _hasLoadedReadStates = true;
    try {
      final db = await LocalDbHelper.instance.database;
      await db.execute('''
        CREATE TABLE IF NOT EXISTS chat_read_states (
          thread_key TEXT PRIMARY KEY,
          read_at TEXT NOT NULL
        )
      ''');
      final rows = await db.query('chat_read_states');
      for (final row in rows) {
        final key = row['thread_key']?.toString();
        final rawReadAt = row['read_at']?.toString();
        if (key == null || rawReadAt == null) continue;
        final parsed = DateTime.tryParse(rawReadAt);
        if (parsed != null) {
          _readThreadTimestamps[key] = parsed;
        }
      }
    } catch (_) {
      // Ignore in widget tests where sqflite platform channel is unavailable.
    }
  }

  bool isThreadUnread(ChatThreadSummary thread) {
    if (thread.isLastSenderMe) return false;
    final readAt =
        _readThreadTimestamps[_threadKey(thread.productId, thread.counterpartId)];
    if (readAt == null) return true;
    return thread.lastMessageAt.toUtc().isAfter(readAt.toUtc());
  }

  int get unreadChatCount => _threads.where(isThreadUnread).length;

  void markThreadAsRead({
    required String productId,
    required String counterpartId,
    DateTime? readAt,
  }) {
    final key = _threadKey(productId, counterpartId);
    final nextTime = (readAt ?? DateTime.now()).toUtc();
    final existing = _readThreadTimestamps[key]?.toUtc();
    if (existing != null && !nextTime.isAfter(existing)) return;
    _readThreadTimestamps[key] = nextTime;
    _safeNotify();
    _persistReadState(key, nextTime);
  }

  Future<void> _persistReadState(String key, DateTime readAt) async {
    if (kIsWeb) return;
    try {
      final db = await LocalDbHelper.instance.database;
      await db.execute('''
        CREATE TABLE IF NOT EXISTS chat_read_states (
          thread_key TEXT PRIMARY KEY,
          read_at TEXT NOT NULL
        )
      ''');
      await db.insert(
        'chat_read_states',
        {
          'thread_key': key,
          'read_at': readAt.toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
      // Ignore in widget tests where sqflite platform channel is unavailable.
    }
  }

  /// Returns the latest accepted negotiated price for [productId] for the
  /// current user only, or `null` if none exists.
  Future<int?> fetchAcceptedOfferPriceForProduct(String productId) {
    return _repository.fetchAcceptedOfferPriceForProduct(productId);
  }

  /// Loads active chat/negotiation threads for the current user (buyer or seller).
  Future<void> loadChatThreads() async {
    _isLoadingThreads = true;
    _threadsErrorMessage = null;
    _safeNotify();

    try {
      await _ensureReadStatesLoaded();
      final fetched = await _repository.fetchChatThreads();
      _threads
        ..clear()
        ..addAll(fetched);
    } on ChatFailure catch (e) {
      _threadsErrorMessage = e.message;
    } catch (_) {
      _threadsErrorMessage = 'Gagal memuat daftar percakapan.';
    } finally {
      _isLoadingThreads = false;
      _safeNotify();
    }
  }

  bool get isEmpty => !_isLoading && _errorMessage == null && _messages.isEmpty;
  bool get hasFatalError =>
      !_isLoading && _errorMessage != null && _messages.isEmpty;

  String? get currentUserId =>
      _currentUserIdOverride ?? _repository.currentUserId;

  bool get isNegotiable => _product?.isNegotiable ?? true;

  /// Returns the latest accepted negotiation offer, if any.
  ChatMessage? get latestAcceptedOffer {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isAcceptedOffer) {
        return _messages[i];
      }
    }
    return null;
  }

  /// Returns the latest pending negotiation offer, if any.
  ChatMessage? get latestPendingOffer {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isPendingOffer) {
        return _messages[i];
      }
    }
    return null;
  }

  /// Returns whether the current user is allowed to approve or reject [message].
  bool canRespondToOffer(ChatMessage message) {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return false;
    return message.isPendingOffer && message.receiverId == uid;
  }

  /// Initializes chat context, loads product summary & chat history, and subscribes
  /// to realtime updates.
  Future<void> initialize({
    required String productId,
    required String counterpartId,
    ChatProductSummary? initialProduct,
    String? initialCounterpartName,
    String? currentUserIdOverride,
  }) async {
    _productId = productId;
    _counterpartId = counterpartId;
    _currentUserIdOverride = currentUserIdOverride;
    if (initialProduct != null) {
      _product = initialProduct;
    }
    if (initialCounterpartName != null && initialCounterpartName.isNotEmpty) {
      _counterpartName = initialCounterpartName;
    }

    await _notificationService.initialize();
    await loadChat();
    _subscribeRealtime();
  }

  /// Fetches (or refreshes) product summary, counterpart display name, and chat messages.
  Future<void> loadChat({bool silent = false}) async {
    final productId = _productId;
    final counterpartId = _counterpartId;
    if (productId == null || counterpartId == null) return;

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      _actionErrorMessage = null;
      _safeNotify();
    }

    try {
      // Fetch product summary if not already loaded, or refresh quietly.
      try {
        final fetchedProduct =
            await _repository.fetchProductSummary(productId);
        if (fetchedProduct != null) {
          _product = fetchedProduct;
        }
      } catch (_) {
        // Keep initialProduct if available; message fetch below determines fatal state.
      }

      if (_counterpartName == null || _counterpartName!.isEmpty) {
        final fetchedName =
            await _repository.fetchUserDisplayName(counterpartId);
        if (fetchedName != null && fetchedName.isNotEmpty) {
          _counterpartName = fetchedName;
        }
      }

      final fetchedMessages = await _repository.fetchMessages(
        productId: productId,
        counterpartId: counterpartId,
      );

      _messages
        ..clear()
        ..addAll(fetchedMessages);

      for (final msg in _messages) {
        if (msg.isAcceptedOffer) {
          _notifiedAcceptedOfferIds.add(msg.id);
        }
      }

      _errorMessage = null;
    } on ChatFailure catch (e) {
      if (_messages.isEmpty) {
        _errorMessage = e.message;
      } else {
        _actionErrorMessage = e.message;
      }
    } catch (_) {
      const fallback =
          'Terjadi kesalahan saat memuat percakapan. Silakan coba lagi.';
      if (_messages.isEmpty) {
        _errorMessage = fallback;
      } else {
        _actionErrorMessage = fallback;
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Sends a regular text chat message.
  Future<bool> sendTextMessage(String text) async {
    final productId = _productId;
    final counterpartId = _counterpartId;
    if (productId == null || counterpartId == null || _isSending) return false;

    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    _isSending = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.sendMessage(
        productId: productId,
        receiverId: counterpartId,
        message: trimmed,
      );
      _upsertMessage(created);
      _isSending = false;
      _safeNotify();
      return true;
    } on ChatFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSending = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengirim pesan. Silakan coba lagi.';
      _isSending = false;
      _safeNotify();
      return false;
    }
  }

  /// Submits a new negotiation price offer.
  Future<bool> submitOffer({
    required int offerPrice,
    String? note,
  }) async {
    final productId = _productId;
    final counterpartId = _counterpartId;
    if (productId == null || counterpartId == null || _isSending) return false;

    if (offerPrice <= 0) {
      _actionErrorMessage = 'Nominal tawaran harus lebih dari Rp 0.';
      _safeNotify();
      return false;
    }

    if (_product != null && !_product!.isNegotiable) {
      _actionErrorMessage = 'Produk ini tidak menerima tawaran nego.';
      _safeNotify();
      return false;
    }

    _isSending = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final created = await _repository.sendNegotiationOffer(
        productId: productId,
        receiverId: counterpartId,
        offerPrice: offerPrice,
        note: note,
      );
      _upsertMessage(created);
      _isSending = false;
      _safeNotify();
      return true;
    } on ChatFailure catch (e) {
      _actionErrorMessage = e.message;
      _isSending = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengirim tawaran nego. Silakan coba lagi.';
      _isSending = false;
      _safeNotify();
      return false;
    }
  }

  /// Approves (`OfferStatus.accepted`) or rejects (`OfferStatus.rejected`) an offer.
  ///
  /// Triggers a local notification via [ChatNotificationService] when approved.
  Future<bool> respondToOffer({
    required ChatMessage offerMessage,
    required OfferStatus decision,
  }) async {
    if (_updatingOfferId != null) return false;
    if (decision != OfferStatus.accepted && decision != OfferStatus.rejected) {
      return false;
    }

    _updatingOfferId = offerMessage.id;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final updated = await _repository.updateOfferStatus(
        chatId: offerMessage.id,
        status: decision,
      );
      _upsertMessage(updated);

      if (decision == OfferStatus.accepted) {
        await _triggerAcceptedNotificationIfNeeded(updated);
      }

      _updatingOfferId = null;
      _safeNotify();
      return true;
    } on ChatFailure catch (e) {
      _actionErrorMessage = e.message;
      _updatingOfferId = null;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage =
          'Gagal memperbarui status tawaran. Silakan coba lagi.';
      _updatingOfferId = null;
      _safeNotify();
      return false;
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void _subscribeRealtime() {
    final productId = _productId;
    if (productId == null) return;

    if (_channel != null) {
      _repository.unsubscribeChannel(_channel);
      _channel = null;
    }

    _channel = _repository.subscribeToProductChats(
      productId: productId,
      onInsert: (message) {
        if (!_belongsToConversation(message)) return;
        _upsertMessage(message);
        _safeNotify();
      },
      onUpdate: (message) async {
        if (!_belongsToConversation(message)) return;
        final previousIndex =
            _messages.indexWhere((existing) => existing.id == message.id);
        final wasAccepted = previousIndex >= 0 &&
            _messages[previousIndex].isAcceptedOffer;
        _upsertMessage(message);
        _safeNotify();

        if (message.isAcceptedOffer && !wasAccepted) {
          await _triggerAcceptedNotificationIfNeeded(message);
        }
      },
    );
  }

  bool _belongsToConversation(ChatMessage message) {
    final uid = currentUserId;
    final counterpartId = _counterpartId;
    if (uid == null || counterpartId == null) return false;
    return (message.senderId == uid && message.receiverId == counterpartId) ||
        (message.senderId == counterpartId && message.receiverId == uid);
  }

  void _upsertMessage(ChatMessage incoming) {
    final index = _messages.indexWhere((m) => m.id == incoming.id);
    if (index >= 0) {
      _messages[index] = incoming;
    } else {
      _messages.add(incoming);
      _messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
  }

  Future<void> _triggerAcceptedNotificationIfNeeded(
    ChatMessage acceptedMessage,
  ) async {
    if (_notifiedAcceptedOfferIds.contains(acceptedMessage.id)) return;
    _notifiedAcceptedOfferIds.add(acceptedMessage.id);

    final agreedPrice = acceptedMessage.offerPrice ?? _product?.price ?? 0;
    final productTitle = _product?.title ?? 'Produk Preloved';

    await _notificationService.showOfferAcceptedNotification(
      productTitle: productTitle,
      agreedPrice: agreedPrice,
    );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final activeChannel = _channel;
    _channel = null;
    if (activeChannel != null) {
      _repository.unsubscribeChannel(activeChannel);
    }
    super.dispose();
  }
}
