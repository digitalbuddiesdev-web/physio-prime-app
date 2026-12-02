import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/presentation/appointments_screen.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/auth/presentation/profile_screen.dart';
import 'package:physio_prime_app/features/dashboard/data/dashboard_repository.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/dashboard/domain/prescription_model.dart';
import 'package:physio_prime_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:physio_prime_app/features/dashboard/providers/dashboard_provider.dart';

class _SignedInAuthRepository extends AuthRepository {
  _SignedInAuthRepository() : super(ApiClient());

  static final _user = UserModel.fromJson(<String, dynamic>{
    'id': 'u1',
    'email': 'test@example.com',
    'name': 'Test User',
  });

  @override
  bool get isAuthenticated => true;

  @override
  Future<UserModel> syncUserProfile() async => _user;
}

class _NoopDashboardRepository extends DashboardRepository {
  _NoopDashboardRepository() : super(ApiClient());

  @override
  Future<List<NotificationModel>> getNotifications() async => const <NotificationModel>[];
}

class _EmptyNotificationsController extends NotificationsController {
  _EmptyNotificationsController() : super(_NoopDashboardRepository(), () => true);
}

List<Override> _baseOverrides() {
  return <Override>[
    authRepositoryProvider.overrideWith((ref) => _SignedInAuthRepository()),
    notificationsProvider.overrideWith((ref) => _EmptyNotificationsController()),
  ];
}

void main() {
  setUp(() {
    markAppInitialized();
  });

  test('appointmentByIdProvider returns null when appointments failed', () async {
    final container = ProviderContainer(
      overrides: <Override>[
        appointmentsProvider.overrideWith(
          (ref) => Future<List<AppointmentModel>>.error(StateError('boom')),
        ),
      ],
    );
    addTearDown(container.dispose);

    try {
      await container.read(appointmentsProvider.future);
    } catch (_) {
      // Provider is now in error state.
    }

    expect(container.read(appointmentByIdProvider('a1')), isNull);
  });

  testWidgets('DashboardScreen builds when appointments and prescriptions failed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides(),
          appointmentsProvider.overrideWith(
            (ref) => Future<List<AppointmentModel>>.error(StateError('boom')),
          ),
          prescriptionsProvider.overrideWith(
            (ref) => Future<List<PrescriptionModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('ProfileScreen builds when appointments failed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides(),
          appointmentsProvider.overrideWith(
            (ref) => Future<List<AppointmentModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('AppointmentsScreen builds when appointments failed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides(),
          appointmentsProvider.overrideWith(
            (ref) => Future<List<AppointmentModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: AppointmentsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AppointmentsScreen), findsOneWidget);
  });
}
