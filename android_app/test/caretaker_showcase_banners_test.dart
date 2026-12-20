import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/booking/presentation/booking_menu_screen.dart';
import 'package:physio_prime_app/features/content/presentation/caretaker_modal.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/doctors/providers/doctors_provider.dart';
import 'package:physio_prime_app/features/home/domain/category_model.dart';
import 'package:physio_prime_app/features/home/domain/symptom_model.dart';
import 'package:physio_prime_app/features/home/presentation/home_screen.dart';
import 'package:physio_prime_app/features/home/presentation/widgets/showcase_banners.dart';
import 'package:physio_prime_app/features/home/providers/home_provider.dart';

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('HeroShowcaseCarousel swipes through all 6 showcase slides cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: HeroShowcaseCarousel(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Slide 1: Physiotherapy
    expect(find.text('Book Appointment'), findsOneWidget);

    // Swipe to Slide 2: Caretaker & Nursing
    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('Request Caretaker'), findsOneWidget);

    // Swipe to Slide 3: Tele-Rehab
    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('Consult Online'), findsOneWidget);

    // Swipe to Slide 4: Sports & Joint Rehab
    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('Explore Rehab'), findsOneWidget);

    // Swipe to Slide 5: Clinical Home Nursing
    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('Request Nurse'), findsOneWidget);

    // Swipe to Slide 6: OT & Speech Rehab
    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('Book Therapy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'HomeScreen CaretakerShowcaseSection pre-selects requested service in CaretakerScreen',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const HomeScreen(),
        ),
        GoRoute(
          path: '/caretaker',
          builder: (_, state) => CaretakerScreen(
            initialServiceType: state.uri.queryParameters['service'],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appointmentsProvider
              .overrideWith((ref) => Future.value(<AppointmentModel>[])),
          categoriesProvider
              .overrideWith((ref) => Future.value(<CategoryModel>[])),
          symptomsProvider
              .overrideWith((ref) => Future.value(<SymptomModel>[])),
          homeDoctorsProvider
              .overrideWith((ref) => Future.value(<DoctorModel>[])),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CaretakerShowcaseSection), findsOneWidget);
    expect(find.text('Request Caretaker Callback'), findsOneWidget);
    expect(find.text('Nursing Care'), findsOneWidget);

    await tester.ensureVisible(find.text('Nursing Care'));
    await tester.tap(find.text('Nursing Care'));
    await tester.pumpAndSettle();

    expect(find.byType(CaretakerScreen), findsOneWidget);
    expect(find.byIcon(LucideIcons.circleCheck), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BookingMenuScreen displays CaretakerBookingBanner and opens /caretaker',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/bookings',
      routes: [
        GoRoute(
          path: '/bookings',
          builder: (_, _) => const BookingMenuScreen(),
        ),
        GoRoute(
          path: '/caretaker',
          builder: (_, _) => const CaretakerScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appointmentsProvider
              .overrideWith((ref) => Future.value(<AppointmentModel>[])),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CaretakerBookingBanner), findsOneWidget);
    expect(find.text('Need a Home Caretaker or Nurse?'), findsOneWidget);

    await tester.tap(find.text('Need a Home Caretaker or Nurse?'));
    await tester.pumpAndSettle();

    expect(find.byType(CaretakerScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
