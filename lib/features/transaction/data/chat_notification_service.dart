import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/chat_models.dart';

/// Handles local notifications for accepted price negotiation offers.
class ChatNotificationService {
  ChatNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'prelove_nego_channel';
  static const String _channelName = 'Tawaran Nego Prelove.id';
  static const String _channelDescription =
      'Notifikasi saat tawaran negosiasi harga disetujui';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// Initializes the local notifications plugin safely on supported platforms.
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings();
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Buka notifikasi',
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
    );

    try {
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } on MissingPluginException {
      // Safely ignore on platforms or test environments without plugin support.
    } on PlatformException {
      // Notification failure should never crash the chat flow.
    } catch (_) {
      // Fallback guard for unsupported desktop targets (e.g. Windows).
    }
  }

  /// Shows a local notification when a negotiation offer is approved.
  Future<void> showOfferAcceptedNotification({
    required String productTitle,
    required int agreedPrice,
  }) async {
    if (kIsWeb) return;

    if (!_initialized) {
      await initialize();
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );
    const darwinDetails = DarwinNotificationDetails();
    const linuxDetails = LinuxNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
      linux: linuxDetails,
    );

    final notificationId = (productTitle.hashCode ^ agreedPrice) & 0x7FFFFFFF;
    final formattedPrice = formatRupiah(agreedPrice);

    try {
      await _plugin.show(
        notificationId,
        'Tawaran Nego Disetujui!',
        'Tawaran $formattedPrice untuk "$productTitle" telah disetujui.',
        details,
      );
    } on MissingPluginException {
      // Safely ignore in widget tests or unsupported platforms.
    } on PlatformException {
      // Keep UI responsive even if OS notification delivery fails.
    } catch (_) {
      // Guard against unsupported target platforms.
    }
  }
}
