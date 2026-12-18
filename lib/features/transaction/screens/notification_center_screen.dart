import 'package:flutter/material.dart';

import '../../../models/product.dart';
import '../data/notification_repository.dart';

/// Pusat Notifikasi In-App: menampilkan riwayat notifikasi pesanan, dompet,
/// tawaran nego, dan verifikasi seller.
class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({
    super.key,
    this.repository,
  });

  final NotificationRepository? repository;

  @override
  State<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  late final NotificationRepository _repository;
  bool _isLoading = true;
  List<AppNotification> _items = const <AppNotification>[];

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NotificationRepository();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final items = await _repository.fetchNotifications();
    if (!mounted) return;
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  Future<void> _markAllAsRead() async {
    await _repository.markAllAsRead();
    if (!mounted) return;
    setState(() {
      _items = _items
          .map(
            (n) => AppNotification(
              id: n.id,
              userId: n.userId,
              title: n.title,
              body: n.body,
              type: n.type,
              referenceId: n.referenceId,
              isRead: true,
              createdAt: n.createdAt,
            ),
          )
          .toList();
    });
  }

  Future<void> _markOneAsRead(AppNotification item) async {
    if (item.isRead) return;
    await _repository.markAsRead(item.id);
    if (!mounted) return;
    setState(() {
      _items = _items
          .map(
            (n) => n.id == item.id
                ? AppNotification(
                    id: n.id,
                    userId: n.userId,
                    title: n.title,
                    body: n.body,
                    type: n.type,
                    referenceId: n.referenceId,
                    isRead: true,
                    createdAt: n.createdAt,
                  )
                : n,
          )
          .toList();
    });
  }

  (IconData, Color, Color) _iconForType(String type) {
    return switch (type.toLowerCase()) {
      'order' => (
          Icons.local_shipping_outlined,
          const Color(0xFF1D4ED8),
          const Color(0xFFDBEAFE),
        ),
      'wallet' => (
          Icons.account_balance_wallet_outlined,
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7),
        ),
      'nego' => (
          Icons.local_offer_outlined,
          PreloveColors.primary,
          PreloveColors.primaryLight,
        ),
      'verification' => (
          Icons.verified_user_outlined,
          const Color(0xFF7C3AED),
          const Color(0xFFEDE9FE),
        ),
      _ => (
          Icons.notifications_outlined,
          PreloveColors.textSecondary,
          PreloveColors.surfaceSubtle,
        ),
    };
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$d/$m • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any((n) => !n.isRead);

    return Scaffold(
      backgroundColor: PreloveColors.surfaceSubtle,
      appBar: AppBar(
        backgroundColor: PreloveColors.background,
        foregroundColor: PreloveColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pusat Notifikasi',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: PreloveColors.textPrimary,
          ),
        ),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                'Tandai Dibaca',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: PreloveColors.primary,
                ),
              ),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: PreloveColors.border),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: PreloveColors.primary),
            )
          : _items.isEmpty
              ? RefreshIndicator(
                  color: PreloveColors.primary,
                  onRefresh: _loadNotifications,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 140),
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 56,
                        color: PreloveColors.textMuted,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada notifikasi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: PreloveColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 36),
                        child: Text(
                          'Pembaruan pesanan, pengembalian dana, dan status tawaran nego akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: PreloveColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: PreloveColors.primary,
                  onRefresh: _loadNotifications,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final (icon, fg, bg) = _iconForType(item.type);
                      return InkWell(
                        onTap: () => _markOneAsRead(item),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: item.isRead
                                ? PreloveColors.surfaceCard
                                : const Color(0xFFFFF7F5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: item.isRead
                                  ? PreloveColors.border
                                  : const Color(0xFFFED7AA),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(icon, color: fg, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: item.isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w800,
                                              color: PreloveColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (!item.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin:
                                                const EdgeInsets.only(left: 6),
                                            decoration: const BoxDecoration(
                                              color: PreloveColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.body,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: PreloveColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatDate(item.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: PreloveColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
