import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env_config.dart';
import '../features/auth_profile/providers/auth_provider.dart';
import '../features/auth_profile/providers/profile_provider.dart';
import '../features/auth_profile/screens/profile_screen.dart';
import '../features/catalog/models/product_model.dart' hide formatRupiah;
import '../features/catalog/providers/catalog_provider.dart';
import '../features/catalog/screens/home_catalog_screen.dart';
import '../features/catalog/screens/product_detail_screen.dart';
import '../features/catalog/screens/wishlist_screen.dart';
import '../features/seller/providers/seller_catalog_provider.dart';
import '../features/seller/providers/seller_orders_provider.dart';
import '../features/seller/screens/seller_catalog_screen.dart';
import '../features/seller/screens/seller_verification_screen.dart';
import '../features/transaction/models/cart_models.dart';
import '../features/transaction/models/chat_models.dart';
import '../features/transaction/models/order_models.dart';
import '../features/transaction/providers/cart_provider.dart';
import '../features/transaction/providers/chat_provider.dart';
import '../features/transaction/providers/checkout_order_provider.dart';
import '../features/transaction/providers/wallet_provider.dart';
import '../features/transaction/screens/cart_screen.dart';
import '../features/transaction/screens/chat_nego_screen.dart';
import '../features/transaction/screens/checkout_order_screen.dart';
import '../models/product.dart';

/// Main navigation shell for authenticated users.
///
/// Hosts 5 tabs: Beranda (T04), Chat (T07), Keranjang (T08),
/// Toko Saya (T10), and Profil (T03), and wires cross-feature actions.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
    this.autoLoadCatalog = true,
  });

  final int initialIndex;
  final bool autoLoadCatalog;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileProvider = context.read<ProfileProvider?>();
      if (profileProvider != null &&
          profileProvider.profile == null &&
          !profileProvider.isLoading) {
        profileProvider.loadProfile();
      }
      if (widget.autoLoadCatalog) {
        context.read<CartProvider?>()?.loadCart();
        context.read<ChatProvider?>()?.loadChatThreads();
        context.read<CheckoutOrderProvider?>()?.loadOrders(silent: true);
        context.read<SellerOrdersProvider?>()?.loadInitialData();
      }
      _startRealtimeSync();
    });
  }

  void _startRealtimeSync() {
    if (!widget.autoLoadCatalog || !EnvConfig.isConfigured) return;
    try {
      final client = Supabase.instance.client;
      _realtimeChannel = client
          .channel('prelove-realtime-shell')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'products',
            callback: (_) {
              if (!mounted) return;
              context.read<CatalogProvider?>()?.refreshProducts();
              context.read<SellerCatalogProvider?>()?.loadProducts();
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            callback: (_) {
              if (!mounted) return;
              context.read<CatalogProvider?>()?.refreshProducts();
              context.read<CartProvider?>()?.loadCart();
              context.read<SellerOrdersProvider?>()?.loadInitialData();
              context.read<WalletProvider?>()?.loadWallet(silent: true);
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'profiles',
            callback: (_) {
              if (!mounted) return;
              context.read<ProfileProvider?>()?.loadProfile();
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'chats',
            callback: (_) {
              if (!mounted) return;
              context.read<CatalogProvider?>()?.refreshAcceptedOffers();
              context.read<ChatProvider?>()?.loadChatThreads();
              context.read<CartProvider?>()?.loadCart();
            },
          )
          .subscribe();
    } catch (_) {
      // Ignore in widget tests where Supabase is not initialized.
    }
  }

  @override
  void dispose() {
    final channel = _realtimeChannel;
    if (channel != null) {
      try {
        Supabase.instance.client.removeChannel(channel);
      } catch (_) {}
    }
    super.dispose();
  }

  void _refreshTabData(int targetIndex, {required bool canSell}) {
    if (!mounted) return;
    if (targetIndex == 0) {
      if (widget.autoLoadCatalog) {
        context.read<CatalogProvider?>()?.refreshProducts();
      }
      return;
    }
    if (targetIndex == 1) {
      context.read<ChatProvider?>()?.loadChatThreads();
      return;
    }
    if (targetIndex == 2) {
      context.read<CartProvider?>()?.loadCart();
      return;
    }
    if (canSell && targetIndex == 3) {
      context.read<SellerCatalogProvider?>()?.loadProducts();
      return;
    }
    context.read<ProfileProvider?>()?.loadProfile();
  }

  void _selectTab(int index, {required bool canSell}) {
    final targetIndex = (!canSell && index == 3) ? 4 : index;
    if (_currentIndex == targetIndex) {
      _refreshTabData(targetIndex, canSell: canSell);
      return;
    }
    setState(() => _currentIndex = targetIndex);
    _refreshTabData(targetIndex, canSell: canSell);
  }

  Future<void> _openProductDetail(ProductModel product) async {
    final catalogProvider = context.read<CatalogProvider>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: catalogProvider,
          child: ProductDetailScreen(
            product: product,
            onChatNegoTap: _openChatNego,
            onAddToCartTap: _addProductToCart,
          ),
        ),
      ),
    );
    if (mounted && widget.autoLoadCatalog) {
      context.read<CatalogProvider?>()?.refreshProducts();
    }
  }

  Future<void> _openWishlist() async {
    final catalogProvider = context.read<CatalogProvider>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: catalogProvider,
          child: WishlistScreen(onProductTap: _openProductDetail),
        ),
      ),
    );
    if (mounted && widget.autoLoadCatalog) {
      context.read<CatalogProvider?>()?.refreshProducts();
    }
  }

  bool _isOwnProduct(ProductModel product) {
    final currentUserId = context.read<AuthProvider?>()?.currentUser?.id;
    return currentUserId != null &&
        product.sellerId.isNotEmpty &&
        currentUserId == product.sellerId;
  }

  void _openChatNego(ProductModel product) {
    if (_isOwnProduct(product)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Anda tidak dapat menego produk yang Anda jual sendiri.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    if (product.sellerId.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Informasi penjual tidak tersedia untuk produk ini.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatNegoScreen(
          productId: product.id,
          counterpartId: product.sellerId,
          initialProduct: ChatProductSummary(
            id: product.id,
            sellerId: product.sellerId,
            title: product.title,
            price: product.price,
            condition: product.condition,
            city: product.city,
            isNegotiable: product.isNegotiable,
            imageUrl: product.imageUrl,
            status: product.status,
          ),
        ),
      ),
    );
  }

  Future<void> _addProductToCart(ProductModel product) async {
    if (_isOwnProduct(product)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Anda tidak dapat menambahkan produk Anda sendiri ke keranjang.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    final cartProvider = context.read<CartProvider>();
    final added = await cartProvider.addProductToCart(productId: product.id);
    if (!mounted) return;

    if (!added) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              cartProvider.actionErrorMessage ??
                  'Gagal menambahkan barang ke keranjang.',
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${product.title}" ditambahkan ke keranjang.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Lihat',
            textColor: Colors.white,
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
              _selectTab(2, canSell: true);
            },
          ),
        ),
      );
  }

  Future<void> _openCheckout(
    List<CartItem> selectedItems,
    CartPriceSummary _,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutOrderScreen(initialItems: selectedItems),
      ),
    );
    if (!mounted) return;
    context.read<CartProvider?>()?.loadCart();
    if (widget.autoLoadCatalog) {
      context.read<CatalogProvider?>()?.refreshProducts();
    }
  }

  Widget _buildCurrentTab(BuildContext context, {required bool canSell}) {
    final safeIndex = canSell ? _currentIndex : _currentIndex.clamp(0, 3);
    switch (safeIndex) {
      case 0:
        return HomeCatalogScreen(
          autoLoad: widget.autoLoadCatalog,
          onProductTap: _openProductDetail,
          onWishlistTap: _openWishlist,
          onCartTap: () => _selectTab(2, canSell: canSell),
          onStartSellingTap: () {
            if (canSell) {
              _selectTab(3, canSell: canSell);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SellerVerificationScreen(),
                ),
              );
            }
          },
        );
      case 1:
        return _ChatHubTab(
          onExploreCatalog: () => _selectTab(0, canSell: canSell),
        );
      case 2:
        return CartScreen(
          provider: context.read<CartProvider>(),
          onCheckout: _openCheckout,
          onExploreCatalog: () => _selectTab(0, canSell: canSell),
        );
      case 3:
        return canSell ? const SellerCatalogScreen() : const ProfileScreen();
      case 4:
      default:
        return const ProfileScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSell =
        context.watch<ProfileProvider?>()?.profile?.isSellerOrAdmin ?? false;
    final cartCount = context.watch<CartProvider?>()?.items.length ?? 0;
    final unreadChatCount = context.watch<ChatProvider?>()?.unreadChatCount ?? 0;
    final sellerOrdersProvider = context.watch<SellerOrdersProvider?>();
    final sellerBadgeCount = canSell
        ? (sellerOrdersProvider?.pendingCount ?? 0) +
            (sellerOrdersProvider?.packedCount ?? 0)
        : 0;
    final buyerOrders =
        context.watch<CheckoutOrderProvider?>()?.orders ?? const <OrderRecord>[];
    final buyerActiveOrderCount = buyerOrders
        .where(
          (o) =>
              o.status == OrderStatus.pending ||
              o.status == OrderStatus.packed ||
              o.status == OrderStatus.shipped,
        )
        .length;

    final displayIndex = canSell
        ? _currentIndex
        : (_currentIndex == 4 ? 3 : _currentIndex.clamp(0, 3));

    return Scaffold(
      body: _buildCurrentTab(context, canSell: canSell),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: displayIndex,
        onTap: (index) => _selectTab(index, canSell: canSell),
        type: BottomNavigationBarType.fixed,
        backgroundColor: PreloveColors.background,
        selectedItemColor: PreloveColors.primary,
        unselectedItemColor: PreloveColors.textSecondary,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: unreadChatCount > 0,
              backgroundColor: PreloveColors.primary,
              label: Text(
                unreadChatCount > 99 ? '99+' : '$unreadChatCount',
                style: const TextStyle(fontSize: 10),
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            activeIcon: Badge(
              isLabelVisible: unreadChatCount > 0,
              backgroundColor: PreloveColors.primary,
              label: Text(
                unreadChatCount > 99 ? '99+' : '$unreadChatCount',
                style: const TextStyle(fontSize: 10),
              ),
              child: const Icon(Icons.chat_bubble_rounded),
            ),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              backgroundColor: PreloveColors.primary,
              label: Text(
                cartCount > 99 ? '99+' : '$cartCount',
                style: const TextStyle(fontSize: 10),
              ),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: cartCount > 0,
              backgroundColor: PreloveColors.primary,
              label: Text(
                cartCount > 99 ? '99+' : '$cartCount',
                style: const TextStyle(fontSize: 10),
              ),
              child: const Icon(Icons.shopping_cart_rounded),
            ),
            label: 'Keranjang',
          ),
          if (canSell)
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: sellerBadgeCount > 0,
                backgroundColor: PreloveColors.primary,
                smallSize: 8,
                child: const Icon(Icons.storefront_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: sellerBadgeCount > 0,
                backgroundColor: PreloveColors.primary,
                smallSize: 8,
                child: const Icon(Icons.storefront_rounded),
              ),
              label: 'Toko Saya',
            ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: buyerActiveOrderCount > 0,
              backgroundColor: PreloveColors.primary,
              smallSize: 8,
              child: const Icon(Icons.person_outline_rounded),
            ),
            activeIcon: Badge(
              isLabelVisible: buyerActiveOrderCount > 0,
              backgroundColor: PreloveColors.primary,
              smallSize: 8,
              child: const Icon(Icons.person_rounded),
            ),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _ChatHubTab extends StatefulWidget {
  const _ChatHubTab({required this.onExploreCatalog});

  final VoidCallback onExploreCatalog;

  @override
  State<_ChatHubTab> createState() => _ChatHubTabState();
}

class _ChatHubTabState extends State<_ChatHubTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChatProvider?>()?.loadChatThreads();
    });
  }

  Future<void> _refreshThreads() async {
    await context.read<ChatProvider?>()?.loadChatThreads();
  }

  Future<void> _openThread(ChatThreadSummary thread) async {
    context.read<ChatProvider?>()?.markThreadAsRead(
          productId: thread.productId,
          counterpartId: thread.counterpartId,
          readAt: thread.lastMessageAt,
        );
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatNegoScreen(
          productId: thread.productId,
          counterpartId: thread.counterpartId,
          counterpartName: thread.counterpartName,
          initialProduct: ChatProductSummary(
            id: thread.productId,
            sellerId: thread.sellerId,
            title: thread.productTitle,
            price: thread.productPrice,
            condition: 'Preloved',
            city: '',
            imageUrl: thread.productImageUrl,
            sellerName: thread.counterpartName,
          ),
        ),
      ),
    );
    if (!mounted) return;
    _refreshThreads();
  }

  String _formatTime(DateTime dateTime) {
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider?>();
    final isLoading = chatProvider?.isLoadingThreads ?? false;
    final error = chatProvider?.threadsErrorMessage;
    final threads = chatProvider?.threads ?? const <ChatThreadSummary>[];

    return Scaffold(
      backgroundColor: PreloveColors.background,
      appBar: AppBar(
        title: const Text(
          'Chat & Tawaran Nego',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: PreloveColors.textPrimary,
          ),
        ),
        backgroundColor: PreloveColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: isLoading ? null : _refreshThreads,
            icon: const Icon(
              Icons.refresh_rounded,
              color: PreloveColors.textSecondary,
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: PreloveColors.border, height: 1),
        ),
      ),
      body: isLoading && threads.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: PreloveColors.primary),
            )
          : (error != null && threads.isEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 48,
                          color: PreloveColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _refreshThreads,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PreloveColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : threads.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 56,
                              color: PreloveColors.textMuted,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Belum Ada Percakapan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: PreloveColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Buka detail barang preloved di Beranda, lalu tekan tombol Chat Nego untuk menawar harga dengan penjual.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: PreloveColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: widget.onExploreCatalog,
                              icon: const Icon(Icons.explore_outlined),
                              label: const Text('Jelajahi Katalog'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PreloveColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _refreshThreads,
                      color: PreloveColors.primary,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: threads.length,
                        separatorBuilder: (_, _) => const Divider(
                          color: PreloveColors.border,
                          height: 1,
                          indent: 76,
                        ),
                        itemBuilder: (context, index) {
                          final thread = threads[index];
                          final isUnread =
                              chatProvider?.isThreadUnread(thread) ?? false;
                          final hasOffer = thread.lastOfferPrice != null;
                          final subtitleText = hasOffer
                              ? 'Tawaran nego: ${formatRupiah(thread.lastOfferPrice!)}'
                              : (thread.isLastSenderMe
                                  ? 'Anda: ${thread.lastMessage}'
                                  : thread.lastMessage);

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor: PreloveColors.primaryLight,
                              backgroundImage:
                                  (thread.productImageUrl != null &&
                                          thread.productImageUrl!.isNotEmpty)
                                      ? NetworkImage(thread.productImageUrl!)
                                      : null,
                              child: (thread.productImageUrl == null ||
                                      thread.productImageUrl!.isEmpty)
                                  ? const Icon(
                                      Icons.shopping_bag_outlined,
                                      color: PreloveColors.primary,
                                    )
                                  : null,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    thread.counterpartName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: PreloveColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (isUnread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: const BoxDecoration(
                                      color: PreloveColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                Text(
                                  _formatTime(thread.lastMessageAt),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: PreloveColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(
                                  thread.productTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: PreloveColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        subtitleText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: PreloveColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    if (thread.lastOfferStatus != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: thread.lastOfferStatus ==
                                                  OfferStatus.accepted
                                              ? PreloveColors.negoBg
                                              : PreloveColors.surfaceSubtle,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          thread.lastOfferStatus!.label,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: thread.lastOfferStatus ==
                                                    OfferStatus.accepted
                                                ? PreloveColors.negoText
                                                : PreloveColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            onTap: () => _openThread(thread),
                          );
                        },
                      ),
                    ),
    );
  }
}
