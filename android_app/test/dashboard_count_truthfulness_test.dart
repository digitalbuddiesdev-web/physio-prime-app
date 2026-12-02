import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/appointments/data/appointments_repository.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/dashboard/data/dashboard_repository.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/dashboard/domain/prescription_model.dart';
import 'package:physio_prime_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:physio_prime_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _SignedInAuthRepository extends AuthRepository {
  _SignedInAuthRepository() : super(ApiClient());

  static final UserModel user = UserModel.fromJson(<String, dynamic>{
    'id': 'dashboard-user',
    'email': 'dashboard@example.com',
    'name': 'Dashboard User',
  });

  @override
  bool get isAuthenticated => true;

  @override
  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {}

  @override
  Future<UserModel> syncUserProfile() async => user;
}

class _ThrowingAppointmentsRepository extends AppointmentsRepository {
  _ThrowingAppointmentsRepository() : super(ApiClient());

  @override
  Future<List<AppointmentModel>> getAppointments() async =>
      throw StateError('appointments unavailable');
}

class _ThrowingDashboardRepository extends DashboardRepository {
  _ThrowingDashboardRepository() : super(ApiClient());

  @override
  Future<List<PrescriptionModel>> getPrescriptions() async =>
      throw StateError('prescriptions unavailable');

  @override
  Future<List<NotificationModel>> getNotifications() async =>
      throw StateError('notifications unavailable');
}

List<Override> _overrides() => <Override>[
      authRepositoryProvider.overrideWith((ref) => _SignedInAuthRepository()),
      appointmentsRepositoryProvider.overrideWith((ref) => _ThrowingAppointmentsRepository()),
      dashboardRepositoryProvider.overrideWith((ref) => _ThrowingDashboardRepository()),
    ];

void main() {
  test('counter providers surface repository failures', () async {
    final container = ProviderContainer(overrides: _overrides());
    addTearDown(container.dispose);

    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
      container.read(appointmentsProvider);
      container.read(prescriptionsProvider);
    }

    expect(container.read(appointmentsProvider).hasError, isTrue);
    expect(container.read(prescriptionsProvider).hasError, isTrue);
  });

  testWidgets('greeting header shows unavailable counters as dashes', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(),
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('–'), findsNWidgets(3));
    expect(find.text('0'), findsNothing);
  });
}
