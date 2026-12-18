import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/chat_models.dart';
import '../providers/cart_provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/offer_input_sheet.dart';
import '../widgets/product_summary_card.dart';

/// Screen 7: Chat & Tawaran Nego Harga.
///
/// Follows unidirectional architecture:
/// `ChatNegoScreen -> ChatProvider -> ChatRepository + ChatNotificationService`.
class ChatNegoScreen extends StatelessWidget {
  const ChatNegoScreen({
    super.key,
    required this.productId,
    required this.counterpartId,
    this.initialProduct,
    this.counterpartName,
    this.provider,
    this.currentUserIdOverride,
  });

  final String productId;
  final String counterpartId;
  final ChatProductSummary? initialProduct;
  final String? counterpartName;
  final ChatProvider? provider;
  final String? currentUserIdOverride;

  @override
  Widget build(BuildContext context) {
    final existingProvider = provider;
    if (existingProvider != null) {
      return ChangeNotifierProvider<ChatProvider>.value(
        value: existingProvider,
        child: _ChatNegoView(
          productId: productId,
          counterpartId: counterpartId,
          initialProduct: initialProduct,
          counterpartName: counterpartName,
          currentUserIdOverride: currentUserIdOverride,
        ),
      );
    }

    return ChangeNotifierProvider<ChatProvider>(
      create: (_) => ChatProvider(),
      child: _ChatNegoView(
        productId: productId,
        counterpartId: counterpartId,
        initialProduct: initialProduct,
        counterpartName: counterpartName,
        currentUserIdOverride: currentUserIdOverride,
      ),
    );
  }
}

class _ChatNegoView extends StatefulWidget {
  const _ChatNegoView({
    required this.productId,
    required this.counterpartId,
    this.initialProduct,
    this.counterpartName,
    this.currentUserIdOverride,
  });

  final String productId;
  final String counterpartId;
  final ChatProductSummary? initialProduct;
  final String? counterpartName;
  final String? currentUserIdOverride;

  @override
  State<_ChatNegoView> createState() => _ChatNegoViewState();
}

class _ChatNegoViewState extends State<_ChatNegoView> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int _lastMessageCount = 0;
  bool _isAddingToCart = false;

  Future<void> _handleAddNegotiatedToCart(
    ChatProductSummary product,
    int agreedPrice,
  ) async {
    if (_isAddingToCart) return;

    CartProvider? cartProvider;
    try {
      cartProvider = Provider.of<CartProvider>(context, listen: false);
    } on ProviderNotFoundException {
      cartProvider = null;
    }

    if (cartProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang belum tersedia.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isAddingToCart = true);
    final added = await cartProvider.addProductToCart(
      productId: product.id,
      agreedPrice: agreedPrice,
    );
    if (!mounted) return;
    setState(() => _isAddingToCart = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added
                ? '"${product.title}" ditambahkan ke keranjang dengan harga nego ${formatRupiah(agreedPrice)}.'
                : (cartProvider.actionErrorMessage ??
                    'Gagal menambahkan ke keranjang.'),
          ),
          backgroundColor: added ? PreloveColors.negoText : Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChatProvider>().initialize(
            productId: widget.productId,
            counterpartId: widget.counterpartId,
            initialProduct: widget.initialProduct,
            initialCounterpartName: widget.counterpartName,
            currentUserIdOverride: widget.currentUserIdOverride,
          );
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSendText() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<ChatProvider>();
    final sent = await provider.sendTextMessage(text);
    if (!mounted) return;
    if (sent) {
      _messageController.clear();
      _scrollToBottom();
    }
  }

  Future<void> _handleOpenOfferSheet() async {
    final provider = context.read<ChatProvider>();
    final submission = await OfferInputSheet.show(
      context,
      product: provider.product,
    );
    if (!mounted || submission == null) return;

    final sent = await provider.submitOffer(
      offerPrice: submission.offerPrice,
      note: submission.note,
    );
    if (!mounted) return;
    if (sent) {
      _scrollToBottom();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tawaran ${formatRupiah(submission.offerPrice)} berhasil dikirim.',
          ),
          backgroundColor: PreloveColors.textPrimary,
        ),
      );
    }
  }

  Future<void> _handleRespondOffer(
    ChatMessage offerMessage,
    OfferStatus decision,
  ) async {
    final provider = context.read<ChatProvider>();
    final ok = await provider.respondToOffer(
      offerMessage: offerMessage,
      decision: decision,
    );
    if (!mounted || !ok) return;

    final priceText = formatRupiah(offerMessage.offerPrice ?? 0);
    final snackText = decision == OfferStatus.accepted
        ? 'Tawaran $priceText disetujui! Notifikasi lokal dikirim.'
        : 'Tawaran $priceText ditolak.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(snackText),
        backgroundColor: decision == OfferStatus.accepted
            ? PreloveColors.negoText
            : PreloveColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final messages = chatProvider.messages;

    if (messages.length > _lastMessageCount) {
      _lastMessageCount = messages.length;
      _scrollToBottom();
    } else if (messages.length < _lastMessageCount) {
      _lastMessageCount = messages.length;
    }

    final product = chatProvider.product;
    final title = chatProvider.counterpartName?.trim().isNotEmpty == true
        ? chatProvider.counterpartName!
        : 'Chat & Nego';

    return Scaffold(
      backgroundColor: PreloveColors.background,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: PreloveColors.border),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PreloveColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Chat & Tawaran Nego Harga',
              style: TextStyle(
                color: PreloveColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: chatProvider.isLoading
                ? null
                : () => chatProvider.loadChat(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang percakapan',
          ),
        ],
      ),
      body: Column(
        children: [
          if (product != null)
            Builder(
              builder: (context) {
                CartProvider? cartProvider;
                try {
                  cartProvider = Provider.of<CartProvider>(context, listen: true);
                } on ProviderNotFoundException {
                  cartProvider = null;
                }
                final acceptedOffer = chatProvider.latestAcceptedOffer;
                final activeUserId = widget.currentUserIdOverride ??
                    chatProvider.currentUserId ??
                    '';
                final isBuyer =
                    activeUserId.isNotEmpty && activeUserId != product.sellerId;
                final isInCart = cartProvider?.items
                        .any((item) => item.productId == product.id) ??
                    false;

                return ProductSummaryCard(
                  product: product,
                  acceptedOffer: acceptedOffer,
                  isBusy: chatProvider.isSending || chatProvider.isLoading,
                  isInCart: isInCart,
                  isAddingToCart: _isAddingToCart,
                  onTapOffer: (product.isNegotiable && !product.isSold)
                      ? _handleOpenOfferSheet
                      : null,
                  onAddToCart: (isBuyer &&
                          !product.isSold &&
                          acceptedOffer?.offerPrice != null)
                      ? () => _handleAddNegotiatedToCart(
                            product,
                            acceptedOffer!.offerPrice!,
                          )
                      : null,
                );
              },
            ),
          if (chatProvider.actionErrorMessage != null)
            _ActionErrorBanner(
              message: chatProvider.actionErrorMessage!,
              onDismiss: chatProvider.clearActionError,
            ),
          Expanded(
            child: _buildChatBody(chatProvider),
          ),
          _ChatComposerBar(
            controller: _messageController,
            isSending: chatProvider.isSending,
            isDisabled: chatProvider.isLoading || chatProvider.hasFatalError,
            canMakeOffer:
                chatProvider.isNegotiable && !(product?.isSold ?? false),
            onSendText: _handleSendText,
            onTapOffer: _handleOpenOfferSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildChatBody(ChatProvider chatProvider) {
    // 1. Loading State
    if (chatProvider.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: PreloveColors.primary),
            SizedBox(height: 14),
            Text(
              'Memuat percakapan & tawaran nego...',
              style: TextStyle(
                color: PreloveColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    // 2. Error State
    if (chatProvider.hasFatalError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFFDC2626),
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Gagal Memuat Percakapan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                chatProvider.errorMessage ??
                    'Terjadi kesalahan saat menghubungi server.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => chatProvider.loadChat(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Coba Lagi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Empty State
    if (chatProvider.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: PreloveColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: PreloveColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Belum Ada Percakapan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tanyakan detail kondisi barang atau langsung ajukan tawaran nego harga kepada penjual.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PreloveColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (chatProvider.isNegotiable) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed:
                      chatProvider.isSending ? null : _handleOpenOfferSheet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.local_offer_outlined, size: 18),
                  label: const Text(
                    'Ajukan Tawaran Nego',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 4. Loaded Chat Stream
    final currentUserId = chatProvider.currentUserId;
    final productPrice = chatProvider.product?.price;

    return RefreshIndicator(
      color: PreloveColors.primary,
      onRefresh: () => chatProvider.loadChat(silent: true),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: chatProvider.messages.length,
        itemBuilder: (context, index) {
          final msg = chatProvider.messages[index];
          final isMine = currentUserId != null && msg.senderId == currentUserId;
          final canRespond = chatProvider.canRespondToOffer(msg);
          final isUpdating = chatProvider.updatingOfferId == msg.id;

          return ChatMessageBubble(
            message: msg,
            isMine: isMine,
            canRespondToOffer: canRespond,
            isUpdatingOffer: isUpdating,
            productPrice: productPrice,
            onAcceptOffer: canRespond
                ? () => _handleRespondOffer(msg, OfferStatus.accepted)
                : null,
            onRejectOffer: canRespond
                ? () => _handleRespondOffer(msg, OfferStatus.rejected)
                : null,
          );
        },
      ),
    );
  }
}

class _ActionErrorBanner extends StatelessWidget {
  const _ActionErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFEF2F2),
        border: Border(
          bottom: BorderSide(color: Color(0xFFFECACA)),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: Color(0xFF991B1B),
            ),
            tooltip: 'Tutup pesan error',
          ),
        ],
      ),
    );
  }
}

class _ChatComposerBar extends StatelessWidget {
  const _ChatComposerBar({
    required this.controller,
    required this.isSending,
    required this.isDisabled,
    required this.canMakeOffer,
    required this.onSendText,
    required this.onTapOffer,
  });

  final TextEditingController controller;
  final bool isSending;
  final bool isDisabled;
  final bool canMakeOffer;
  final VoidCallback onSendText;
  final VoidCallback onTapOffer;

  @override
  Widget build(BuildContext context) {
    final controlsDisabled = isSending || isDisabled;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: const BoxDecoration(
          color: PreloveColors.background,
          border: Border(
            top: BorderSide(color: PreloveColors.border),
          ),
        ),
        child: Row(
          children: [
            Tooltip(
              message: canMakeOffer
                  ? 'Ajukan tawaran nego'
                  : 'Produk tidak bisa dinego',
              child: InkWell(
                onTap: (!controlsDisabled && canMakeOffer) ? onTapOffer : null,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: (!controlsDisabled && canMakeOffer)
                        ? PreloveColors.primaryLight
                        : PreloveColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (!controlsDisabled && canMakeOffer)
                          ? PreloveColors.primary
                          : PreloveColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_offer_outlined,
                        size: 17,
                        color: (!controlsDisabled && canMakeOffer)
                            ? PreloveColors.primary
                            : PreloveColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Nego',
                        style: TextStyle(
                          color: (!controlsDisabled && canMakeOffer)
                              ? PreloveColors.primary
                              : PreloveColors.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !controlsDisabled,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSendText(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  hintStyle: const TextStyle(
                    color: PreloveColors.textMuted,
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: PreloveColors.surfaceSubtle,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: PreloveColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: PreloveColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: PreloveColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 42,
              height: 42,
              child: IconButton.filled(
                onPressed: controlsDisabled ? null : onSendText,
                style: IconButton.styleFrom(
                  backgroundColor: PreloveColors.primary,
                  disabledBackgroundColor:
                      PreloveColors.primary.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                tooltip: 'Kirim pesan',
                icon: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 19),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
