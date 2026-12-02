import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/portal/domain/doctor_models.dart';

/// Native Android System Push Notification Service for PhysioPrime Doctor App.
class PushNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.physioprime.doctor/notifications');
  static const String _deliveredIdsKey = 'physioprime_doctor.pushed_ids';
  static const String _seededBaselineKey =
      'physioprime_doctor.pushed_seeded';

  final Set<String> _memoryDeliveredIds = <String>{};

  static bool get _isFlutterTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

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

  Future<int> syncUnreadNotifications(List<DoctorNotificationModel> items) async {
    if (items.isEmpty) return 0;

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    final storedList =
        prefs?.getStringList(_deliveredIdsKey) ?? const <String>[];
    final delivered = <String>{..._memoryDeliveredIds, ...storedList};
    final isSeeded = prefs?.getBool(_seededBaselineKey) ?? false;

    final unreadItems = items.where((n) => !n.read).toList();
    int pushedCount = 0;

    if (!isSeeded) {
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final key = '${item.id}';
        if (i == 0 && !item.read) {
          final ok = await showPushNotification(
            id: item.id,
            title: item.title,
            body: item.body ?? 'Tap to view your clinical update in PhysioPrime Doctor.',
          );
          if (ok) pushedCount++;
        }
        delivered.add(key);
      }
      await prefs?.setBool(_seededBaselineKey, true);
    } else {
      for (final item in unreadItems) {
        final key = '${item.id}';
        if (delivered.contains(key)) continue;
        delivered.add(key);
        final ok = await showPushNotification(
          id: item.id,
          title: item.title,
          body: item.body ?? 'Tap to view your clinical update in PhysioPrime Doctor.',
        );
        if (ok) pushedCount++;
      }
    }

    _memoryDeliveredIds.addAll(delivered);
    final bounded = delivered.toList();
    final trimmed = bounded.length > 200
        ? bounded.sublist(bounded.length - 200)
        : bounded;
    await prefs?.setStringList(_deliveredIdsKey, trimmed);
    return pushedCount;
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});
