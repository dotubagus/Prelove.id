import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  String? _updatingOfferId;
  String? _errorMessage;
  String? _actionErrorMessage;

  RealtimeChannel? _channel;
  bool _disposed = false;

  ChatProductSummary? get product => _product;
  String? get counterpartName => _counterpartName ?? _product?.sellerName;
  UnmodifiableListView<ChatMessage> get messages =>
      UnmodifiableListView<ChatMessage>(_messages);

  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get updatingOfferId => _updatingOfferId;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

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
