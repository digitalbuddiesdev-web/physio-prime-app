import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/core/widgets/skeleton_card.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/dashboard/data/dashboard_repository.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/doctors/providers/doctors_provider.dart';
import 'package:physio_prime_app/features/home/domain/category_model.dart';
import 'package:physio_prime_app/features/home/domain/location_model.dart';
import 'package:physio_prime_app/features/home/domain/symptom_model.dart';
import 'package:physio_prime_app/features/home/presentation/home_screen.dart';
import 'package:physio_prime_app/features/home/providers/home_provider.dart';

class _NoopDashboardRepository extends DashboardRepository {
  _NoopDashboardRepository() : super(ApiClient());

  @override
  Future<List<NotificationModel>> getNotifications() async => const <NotificationModel>[];
}

class _EmptyNotificationsController extends NotificationsController {
  _EmptyNotificationsController() : super(_NoopDashboardRepository(), () => false);
}

List<dynamic> _baseOverrides() {
  return <dynamic>[
    appointmentsProvider.overrideWith((ref) => Future.value(<AppointmentModel>[])),
    notificationsProvider.overrideWith((ref) => _EmptyNotificationsController()),
  ];
}

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('Home renders shaped skeletons while sections load', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final locations = Completer<MasterLocationsModel>();
    final categories = Completer<List<CategoryModel>>();
    final symptoms = Completer<List<SymptomModel>>();
    final doctors = Completer<List<DoctorModel>>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides().cast<Override>(),
          locationsProvider.overrideWith((ref) => locations.future),
          categoriesProvider.overrideWith((ref) => categories.future),
          symptomsProvider.overrideWith((ref) => symptoms.future),
          homeDoctorsProvider.overrideWith((ref) => doctors.future),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonCard), findsNWidgets(18));
    expect(find.textContaining('Loading clinic details'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home sections show inline errors and Retry invalidates their providers', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var categoryBuilds = 0;
    var symptomBuilds = 0;
    var doctorBuilds = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides().cast<Override>(),
          categoriesProvider.overrideWith((ref) {
            categoryBuilds++;
            return Future<List<CategoryModel>>.error(StateError('boom'));
          }),
          symptomsProvider.overrideWith((ref) {
            symptomBuilds++;
            return Future<List<SymptomModel>>.error(StateError('boom'));
          }),
          homeDoctorsProvider.overrideWith((ref) {
            doctorBuilds++;
            return Future<List<DoctorModel>>.error(StateError('boom'));
          }),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load categories'), findsOneWidget);
    expect(find.text('Could not load symptoms'), findsOneWidget);
    expect(find.text('Could not load doctors'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Retry'), findsNWidgets(3));

    await tester.tap(find.widgetWithText(TextButton, 'Retry').at(0));
    await tester.pumpAndSettle();

    expect(categoryBuilds, equals(2));
    expect(symptomBuilds, equals(1));
    expect(doctorBuilds, equals(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Location picker shows an inline error and Retry', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var locationBuilds = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          ..._baseOverrides().cast<Override>(),
          locationsProvider.overrideWith((ref) {
            locationBuilds++;
            return Future<MasterLocationsModel>.error(StateError('boom'));
          }),
          categoriesProvider.overrideWith((ref) => Future.value(<CategoryModel>[])),
          symptomsProvider.overrideWith((ref) => Future.value(<SymptomModel>[])),
          homeDoctorsProvider.overrideWith((ref) => Future.value(<DoctorModel>[])),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.ancestor(
        of: find.byIcon(LucideIcons.mapPin).first,
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load locations'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(locationBuilds, equals(2));
    expect(tester.takeException(), isNull);
  });
}
