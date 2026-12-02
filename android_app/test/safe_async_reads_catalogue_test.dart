import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/dashboard/data/dashboard_repository.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:physio_prime_app/features/doctors/data/doctors_repository.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/home/domain/category_model.dart';
import 'package:physio_prime_app/features/home/domain/symptom_model.dart';
import 'package:physio_prime_app/features/home/presentation/category_detail_screen.dart';
import 'package:physio_prime_app/features/home/presentation/condition_detail_screen.dart';
import 'package:physio_prime_app/features/home/presentation/home_screen.dart';
import 'package:physio_prime_app/features/home/providers/home_provider.dart';

class _EmptyDoctorsRepository extends DoctorsRepository {
  _EmptyDoctorsRepository() : super(ApiClient());

  @override
  Future<List<DoctorModel>> getDoctors({
    String? city,
    String? area,
    String? symptom,
    String? mode,
    String? category,
    String? search,
    String? gender,
    String? sort,
    String? language,
    int? minExperience,
  }) async =>
      const <DoctorModel>[];
}

class _NoopDashboardRepository extends DashboardRepository {
  _NoopDashboardRepository() : super(ApiClient());

  @override
  Future<List<NotificationModel>> getNotifications() async => const <NotificationModel>[];
}

class _EmptyNotificationsController extends NotificationsController {
  _EmptyNotificationsController() : super(_NoopDashboardRepository(), () => false);
}

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('CategoryDetailScreen builds when categories failed', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          doctorsRepositoryProvider.overrideWithValue(_EmptyDoctorsRepository()),
          categoriesProvider.overrideWith(
            (ref) => Future<List<CategoryModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: CategoryDetailScreen(slug: 'sports-injury')),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CategoryDetailScreen), findsOneWidget);
  });

  testWidgets('ConditionDetailScreen builds when symptom providers failed', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          allSymptomsProvider.overrideWith(
            (ref) => Future<List<SymptomModel>>.error(StateError('boom')),
          ),
          symptomsProvider.overrideWith(
            (ref) => Future<List<SymptomModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: ConditionDetailScreen(slug: 'knee-pain')),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ConditionDetailScreen), findsOneWidget);
  });

  testWidgets('HomeScreen builds when appointments failed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          notificationsProvider.overrideWith((ref) => _EmptyNotificationsController()),
          appointmentsProvider.overrideWith(
            (ref) => Future<List<AppointmentModel>>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
