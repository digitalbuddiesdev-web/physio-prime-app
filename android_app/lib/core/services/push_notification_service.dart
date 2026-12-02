import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../features/dashboard/domain/notification_model.dart';

/// Native Android & System Push Notification Service for PhysioPrime.
/// Bridges live backend notifications (`GET /me/notifications`), booking confirmations,
/// and clinical reminders directly to the Android system notification tray via
/// `com.physioprime.app/notifications` MethodChannel (Android 8.0+ high-importance channel).
class PushNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.physioprime.app/notifications');
  static const String _deliveredIdsKey = 'physioprime.pushed_notification_ids';
  static const String _seededBaselineKey =
      'physioprime.pushed_notifications_seeded';

  final FlutterSecureStorage _storage;
  final Set<String> _memoryDeliveredIds = <String>{};
  bool _memorySeeded = false;

  PushNotificationService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Set<String> get deliveredIds => Set<String>.unmodifiable(_memoryDeliveredIds);

  static bool get _isFlutterTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Requests Android 13+ `POST_NOTIFICATIONS` permission if not already granted.
  Future<bool> ensurePermission() async {
    if (_isFlutterTest || kIsWeb) return true;
    try {
      final status = await Permission.notification.status;
      if (status.isGranted || status.isProvisional) return true;
      final requested = await Permission.notification.request();
      return requested.isGranted || requested.isProvisional;
    } catch (_) {
      return false;
    }
  }

  /// Displays a high-priority system push notification in the device status bar / tray.
  Future<bool> showPushNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (_isFlutterTest || kIsWeb) return false;
    try {
      final result = await _channel.invokeMethod<bool>('showNotification', {
        'id': id,
        'title': title,
        'body': body,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Compares freshly fetched backend notifications against previously delivered IDs
  /// and pushes any newly arrived unread notifications to the Android system tray.
  Future<int> syncUnreadNotifications(List<NotificationModel> items) async {
    if (items.isEmpty) return 0;

    List<String> storedList = const <String>[];
    bool isSeeded = _memorySeeded;
    if (!_isFlutterTest) {
      try {
        final rawJson = await _storage.read(key: _deliveredIdsKey);
        if (rawJson != null && rawJson.isNotEmpty) {
          final decoded = jsonDecode(rawJson);
          if (decoded is List) {
            storedList = decoded.map((e) => e.toString()).toList();
          }
        }
        final seededStr = await _storage.read(key: _seededBaselineKey);
        if (seededStr == 'true') isSeeded = true;
      } catch (_) {}
    }

    final delivered = <String>{..._memoryDeliveredIds, ...storedList};
    final unreadItems = items.where((n) => !n.read).toList();
    int pushedCount = 0;

    if (!isSeeded) {
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (i == 0 && !item.read) {
          final ok = await showPushNotification(
            id: _stableIntId(item.id),
            title: item.title,
            body:
                item.body ?? 'Tap to view your clinical update in PhysioPrime.',
          );
          if (ok) pushedCount++;
        }
        delivered.add(item.id);
      }
      _memorySeeded = true;
      if (!_isFlutterTest) {
        try {
          await _storage.write(key: _seededBaselineKey, value: 'true');
        } catch (_) {}
      }
    } else {
      for (final item in unreadItems) {
        if (delivered.contains(item.id)) continue;
        delivered.add(item.id);
        final ok = await showPushNotification(
          id: _stableIntId(item.id),
          title: item.title,
          body: item.body ?? 'Tap to view your clinical update in PhysioPrime.',
        );
        if (ok) pushedCount++;
      }
    }

    _memoryDeliveredIds.addAll(delivered);
    final bounded = delivered.toList();
    final trimmed = bounded.length > 200
        ? bounded.sublist(bounded.length - 200)
        : bounded;
    if (!_isFlutterTest) {
      try {
        await _storage.write(
          key: _deliveredIdsKey,
          value: jsonEncode(trimmed),
        );
      } catch (_) {}
    }
    return pushedCount;
  }

  static int _stableIntId(String rawId) {
    final parsed = int.tryParse(rawId);
    if (parsed != null) return parsed.abs() % 2147483647;
    return rawId.hashCode.abs() % 2147483647;
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});
