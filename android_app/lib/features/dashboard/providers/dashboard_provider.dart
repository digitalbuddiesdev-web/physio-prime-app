import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/push_notification_service.dart';
import '../../../core/utils/api_error.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/dashboard_repository.dart';
import '../domain/notification_model.dart';
import '../domain/prescription_model.dart';

final prescriptionsProvider = FutureProvider<List<PrescriptionModel>>((ref) async {
  ref.watch(authStateProvider.select((s) => s.user?.id));
  if (!ref.read(authRepositoryProvider).isAuthenticated) {
    return const <PrescriptionModel>[];
  }
  return await ref.read(dashboardRepositoryProvider).getPrescriptions();
});

final notificationsProvider = StateNotifierProvider<NotificationsController, AsyncValue<List<NotificationModel>>>((
  ref,
) {
  ref.watch(authStateProvider.select((s) => s.user?.id));
  return NotificationsController(
    ref.read(dashboardRepositoryProvider),
    () => ref.read(authRepositoryProvider).isAuthenticated,
    pushService: ref.read(pushNotificationServiceProvider),
  );
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.read).length ?? 0;
});

/// Loads notifications, dispatches new unread alerts to the native Android
/// system notification tray, and marks notifications read with optimistic updates.
class NotificationsController extends StateNotifier<AsyncValue<List<NotificationModel>>> {
  final DashboardRepository _repository;
  final bool Function() _isSignedIn;
  final PushNotificationService? _pushService;
  final Set<String> _marking = {};

  NotificationsController(
    this._repository,
    this._isSignedIn, {
    PushNotificationService? pushService,
  })  : _pushService = pushService,
        super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    if (!_isSignedIn()) {
      state = const AsyncValue.data(<NotificationModel>[]);
      return;
    }
    if (!state.hasValue) state = const AsyncValue.loading();
    try {
      final items = await _repository.getNotifications();
      if (mounted) state = AsyncValue.data(items);
      if (items.isNotEmpty && _pushService != null) {
        unawaited(_pushService.syncUnreadNotifications(items));
      }
    } catch (e, st) {
      if (mounted) state = AsyncValue<List<NotificationModel>>.error(e, st).copyWithPrevious(state);
    }
  }

  bool isMarking(String id) => _marking.contains(id);

  /// Returns null on success, or a user-facing error message.
  Future<String?> markRead(String id) async {
    final current = state.valueOrNull;
    if (current == null || _marking.contains(id)) return null;
    final index = current.indexWhere((n) => n.id == id);
    if (index == -1 || current[index].read) return null;

    _marking.add(id);
    final optimistic = [...current]..[index] = current[index].copyWith(read: true);
    state = AsyncValue.data(optimistic);
    try {
      await _repository.markNotificationRead(id);
      return null;
    } catch (e) {
      if (mounted) {
        final latest = state.valueOrNull ?? optimistic;
        final i = latest.indexWhere((n) => n.id == id);
        if (i != -1) {
          state = AsyncValue.data([...latest]..[i] = latest[i].copyWith(read: false));
        }
      }
      return ApiException.from(e).message;
    } finally {
      _marking.remove(id);
    }
  }

  /// Marks every unread notification read via bulk endpoint (with fallback).
  Future<String?> markAllRead() async {
    final current = state.valueOrNull;
    if (current == null || current.every((n) => n.read)) return null;
    final optimistic = current.map((n) => n.copyWith(read: true)).toList();
    state = AsyncValue.data(optimistic);
    try {
      await _repository.markAllNotificationsRead();
      return null;
    } catch (_) {
      state = AsyncValue.data(current);
      String? firstError;
      for (final n in current.where((n) => !n.read)) {
        final error = await markRead(n.id);
        firstError ??= error;
        if (!mounted) break;
      }
      return firstError;
    }
  }
}
