import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/push_notification_service.dart';
import '../../auth/providers/doctor_auth_provider.dart';
import '../data/doctor_repository.dart';
import '../domain/doctor_models.dart';

/// Current doctor's profile (`GET /doctor/profile`).
final doctorProfileProvider = FutureProvider<DoctorProfileModel?>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return null;
  return ref.read(doctorRepositoryProvider).getProfile();
});

/// Filter state for the Appointments tab.
class DoctorAppointmentsFilter {
  final String status; // 'all' | 'upcoming' | 'completed' | 'cancelled' | 'no_show'
  final String? date; // YYYY-MM-DD or null

  const DoctorAppointmentsFilter({
    this.status = 'upcoming',
    this.date,
  });

  DoctorAppointmentsFilter copyWith({
    String? status,
    String? date,
    bool clearDate = false,
  }) {
    return DoctorAppointmentsFilter(
      status: status ?? this.status,
      date: clearDate ? null : (date ?? this.date),
    );
  }
}

final doctorAppointmentsFilterProvider =
    StateProvider<DoctorAppointmentsFilter>((ref) {
  return const DoctorAppointmentsFilter();
});

/// Filtered doctor appointments list (`GET /doctor/appointments`).
final doctorAppointmentsProvider =
    FutureProvider<List<DoctorAppointmentModel>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  final filter = ref.watch(doctorAppointmentsFilterProvider);
  return ref.read(doctorRepositoryProvider).getAppointments(
        date: filter.date,
        status: filter.status == 'all' ? null : filter.status,
      );
});

/// Today's appointments for the Overview dashboard.
final todayDoctorAppointmentsProvider =
    FutureProvider<List<DoctorAppointmentModel>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  final now = DateTime.now();
  final todayStr =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  return ref.read(doctorRepositoryProvider).getAppointments(date: todayStr);
});

/// Doctor's treated patients list (`GET /doctor/patients`).
final doctorPatientsProvider =
    FutureProvider<List<DoctorPatientModel>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  return ref.read(doctorRepositoryProvider).getPatients();
});

/// Patient detail + history (`GET /doctor/patients/:id`).
final doctorPatientDetailProvider =
    FutureProvider.family<DoctorPatientDetailResult, int>((ref, id) async {
  return ref.read(doctorRepositoryProvider).getPatientDetail(id);
});

/// Weekly schedule windows (`GET /doctor/schedules`).
final doctorSchedulesProvider =
    FutureProvider<List<DoctorScheduleWindow>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  return ref.read(doctorRepositoryProvider).getSchedules();
});

/// Service locations & radius (`GET /doctor/locations`).
final doctorLocationsProvider =
    FutureProvider<DoctorLocationsPayload>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const DoctorLocationsPayload();
  return ref.read(doctorRepositoryProvider).getLocations();
});

/// Selected earnings period ('week' | 'month' | 'year').
final doctorEarningsPeriodProvider = StateProvider<String>((ref) => 'month');

/// Earnings summary (`GET /doctor/earnings/summary`).
final doctorEarningsSummaryProvider =
    FutureProvider<DoctorEarningsSummary>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const DoctorEarningsSummary();
  final period = ref.watch(doctorEarningsPeriodProvider);
  return ref
      .read(doctorRepositoryProvider)
      .getEarningsSummary(period: period);
});

/// Earnings 7-day / period chart (`GET /doctor/earnings/chart`).
final doctorEarningsChartProvider =
    FutureProvider<List<DoctorEarningsChartPoint>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  final period = ref.watch(doctorEarningsPeriodProvider);
  return ref.read(doctorRepositoryProvider).getEarningsChart(period: period);
});

/// Patient payment records (`GET /doctor/payments`).
final doctorPaymentsProvider =
    FutureProvider<List<DoctorPaymentRecord>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  return ref.read(doctorRepositoryProvider).getPayments();
});

/// Payout summary (`GET /doctor/payouts/summary`).
final doctorPayoutSummaryProvider =
    FutureProvider<DoctorPayoutSummary>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const DoctorPayoutSummary();
  return ref.read(doctorRepositoryProvider).getPayoutSummary();
});

/// Payout history (`GET /doctor/payouts`).
final doctorPayoutsListProvider =
    FutureProvider<List<DoctorPayoutModel>>((ref) async {
  final auth = ref.watch(doctorAuthProvider);
  if (!auth.isAuthenticated) return const [];
  return ref.read(doctorRepositoryProvider).getPayouts();
});

/// Doctor notifications controller with native Android system tray push syncing.
final doctorNotificationsProvider = StateNotifierProvider<
    DoctorNotificationsController,
    AsyncValue<List<DoctorNotificationModel>>>((ref) {
  final auth = ref.watch(doctorAuthProvider);
  return DoctorNotificationsController(
    ref.read(doctorRepositoryProvider),
    () => auth.isAuthenticated,
    pushService: ref.read(pushNotificationServiceProvider),
  );
});

final doctorUnreadNotificationsCountProvider = Provider<int>((ref) {
  return ref
          .watch(doctorNotificationsProvider)
          .valueOrNull
          ?.where((n) => !n.read)
          .length ??
      0;
});

class DoctorNotificationsController
    extends StateNotifier<AsyncValue<List<DoctorNotificationModel>>> {
  final DoctorRepository _repository;
  final bool Function() _isSignedIn;
  final PushNotificationService? _pushService;

  DoctorNotificationsController(
    this._repository,
    this._isSignedIn, {
    PushNotificationService? pushService,
  })  : _pushService = pushService,
        super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    if (!_isSignedIn()) {
      state = const AsyncValue.data(<DoctorNotificationModel>[]);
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
      if (mounted) {
        state = AsyncValue<List<DoctorNotificationModel>>.error(e, st)
            .copyWithPrevious(state);
      }
    }
  }

  Future<void> markRead(int id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final idx = current.indexWhere((n) => n.id == id);
    if (idx == -1 || current[idx].read) return;
    final updated = [...current]..[idx] = current[idx].copyWith(read: true);
    state = AsyncValue.data(updated);
    try {
      await _repository.markNotificationRead(id);
    } catch (_) {
      if (mounted) state = AsyncValue.data(current);
    }
  }

  Future<void> markAllRead() async {
    final current = state.valueOrNull;
    if (current == null || current.every((n) => n.read)) return;
    state = AsyncValue.data(
      current.map((n) => n.copyWith(read: true)).toList(),
    );
    try {
      await _repository.markAllNotificationsRead();
    } catch (_) {
      if (mounted) state = AsyncValue.data(current);
    }
  }
}
