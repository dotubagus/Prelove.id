import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env_config.dart';

/// Model item notifikasi in-app (`public.notifications`).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      type: map['type']?.toString() ?? 'info',
      referenceId: map['reference_id']?.toString(),
      isRead: map['is_read'] == true,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Repository untuk membaca & menandai notifikasi in-app di `public.notifications`.
class NotificationRepository {
  NotificationRepository({SupabaseClient? client}) : _injectedClient = client;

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

  Future<List<AppNotification>> fetchNotifications() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || userId.isEmpty) {
      return const <AppNotification>[];
    }

    try {
      final rows = await client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      return (rows as List<dynamic>)
          .map((row) => AppNotification.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (_) {
      return const <AppNotification>[];
    }
  }

  Future<int> fetchUnreadCount() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || userId.isEmpty) {
      return 0;
    }
    try {
      final rows = await client
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);
      return (rows as List<dynamic>).length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || notificationId.isEmpty) return;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', userId);
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (_) {}
  }
}
