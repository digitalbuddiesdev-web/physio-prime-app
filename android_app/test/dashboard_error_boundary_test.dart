import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/main.dart' show buildErrorWidget;
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/dashboard/data/dashboard_repository.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:physio_prime_app/features/home/presentation/home_screen.dart';

class _FailingDashboardRepository extends DashboardRepository {
  _FailingDashboardRepository() : super(ApiClient());

  @override
  Future<List<NotificationModel>> getNotifications() async {
    throw StateError('Forbidden');
  }
}

class _ErrorNotificationsController extends NotificationsController {
  _ErrorNotificationsController() : super(_FailingDashboardRepository(), () => false);

  void fail() {
    state = AsyncValue<List<NotificationModel>>.error(StateError('Forbidden'), StackTrace.empty);
  }
}

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('error boundary shows failure without leaking the stack', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildErrorWidget(
          FlutterErrorDetails(exception: StateError('secret stack'), stack: StackTrace.empty),
        ),
      ),
    );

    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.textContaining('Loading clinic details'), findsNothing);
    expect(find.textContaining('secret stack'), findsNothing);
  });

  test('unread notification count is zero when notifications failed', () {
    final controller = _ErrorNotificationsController()..fail();
    final container = ProviderContainer(
      overrides: [
        notificationsProvider.overrideWith((ref) => controller),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(unreadNotificationsCountProvider), 0);
  });

  testWidgets('HomeScreen builds when notifications failed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _ErrorNotificationsController()..fail();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsProvider.overrideWith((ref) => controller),
          appointmentsProvider.overrideWith((ref) => Future.value(<AppointmentModel>[])),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
