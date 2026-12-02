import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:physio_prime_doctor_app/core/router/router_state.dart';
import 'package:physio_prime_doctor_app/features/auth/data/doctor_auth_repository.dart';
import 'package:physio_prime_doctor_app/features/auth/presentation/doctor_login_screen.dart';
import 'package:physio_prime_doctor_app/features/onboarding/presentation/permissions_screen.dart';
import 'package:physio_prime_doctor_app/features/portal/data/doctor_repository.dart';
import 'package:physio_prime_doctor_app/features/portal/domain/doctor_models.dart';
import 'package:physio_prime_doctor_app/features/portal/presentation/doctor_overview_screen.dart';
import 'package:physio_prime_doctor_app/features/portal/providers/doctor_portal_providers.dart';
import 'package:physio_prime_doctor_app/features/splash/presentation/splash_screen.dart';

void main() {
  setUp(() {
    resetAppInitialization();
  });

  group('PhysioPrime Doctor App Domain & UI Tests', () {
    test('DoctorAccountUser enforces role == doctor', () {
      final doc = DoctorAccountUser.fromJson({
        'id': 12,
        'email': 'dr.sharma@physio-prime.in',
        'name': 'Dr. Sharma',
        'role': 'doctor',
      });
      final patient = DoctorAccountUser.fromJson({
        'id': 99,
        'email': 'patient@example.com',
        'name': 'Ramesh',
        'role': 'patient',
      });
      expect(doc.isDoctor, isTrue);
      expect(patient.isDoctor, isFalse);
    });

    test('DoctorAppointmentModel parses post-pay session state and address', () {
      final apt = DoctorAppointmentModel.fromJson({
        'id': 'APT-789012',
        'bookingId': 'APT-789012',
        'mode': 'home',
        'date': '2026-11-28',
        'timeSlot': '10:00-10:45',
        'status': 'upcoming',
        'feePaise': 99900,
        'paymentStatus': 'pending',
        'paymentMode': 'postpay',
        'patientName': 'Anita Verma',
        'patientPhone': '9876543210',
        'sessionStartedAt': '2026-11-28T04:30:00Z',
        'address': {
          'text': 'Flat 202, Lotus Enclave',
          'area': 'Dharampeth',
          'city': 'Nagpur',
        },
      });
      expect(apt.isUpcoming, isTrue);
      expect(apt.isPostpay, isTrue);
      expect(apt.isSessionStarted, isTrue);
      expect(apt.formattedAddress, contains('Dharampeth'));
    });

    test('DoctorRepository.resolveJaasRoom scopes bare bookingId with JaaS appId', () {
      const jwtWithSub = 'hdr.eyJzdWIiOiJ2cGFhcy1tYWdpYy1jb29raWUtOTk5In0.sig';
      expect(
        DoctorRepository.resolveJaasRoom(
          jwt: jwtWithSub,
          room: 'APT-123456',
          appId: 'vpaas-magic-cookie-live',
        ),
        equals('vpaas-magic-cookie-live/APT-123456'),
      );
      expect(
        DoctorRepository.resolveJaasRoom(
          jwt: jwtWithSub,
          room: 'APT-123456',
        ),
        equals('vpaas-magic-cookie-999/APT-123456'),
      );
    });

    testWidgets('Doctor SplashScreen renders logo and DOCTOR PORTAL badge with motion',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              autoNavigate: false,
              minDuration: Duration(milliseconds: 1000),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('DOCTOR PORTAL'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('Doctor PermissionsScreen renders clinical permission cards',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PermissionsScreen(
              initialStatuses: {
                Permission.notification: PermissionStatus.denied,
                Permission.camera: PermissionStatus.denied,
                Permission.microphone: PermissionStatus.denied,
                Permission.locationWhenInUse: PermissionStatus.denied,
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Clinical Practice Permissions'), findsOneWidget);
      expect(find.text('Booking & OTP Alerts'), findsOneWidget);
      expect(find.text('Camera Access'), findsOneWidget);
      expect(find.text('Microphone Access'), findsOneWidget);
      expect(find.text('Clinic & Home-Visit Location'), findsOneWidget);
    });

    testWidgets('DoctorLoginScreen renders Password and WhatsApp OTP switcher',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: DoctorLoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Doctor Sign In'), findsOneWidget);
      expect(find.text('CLINICAL DOCTOR PORTAL'), findsOneWidget);
      expect(find.text('Sign In to Doctor Portal'), findsOneWidget);
    });

    testWidgets('DoctorOverviewScreen renders KPI cards and practice management',
        (tester) async {
      markAppInitialized();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorProfileProvider.overrideWith(
              (ref) => Future.value(
                const DoctorProfileModel(
                  id: 1,
                  name: 'Dr. Aditi Deshmukh',
                  title: 'Senior Sports Physiotherapist',
                  specialty: 'Sports Rehab',
                  slug: 'dr-aditi-deshmukh',
                ),
              ),
            ),
            todayDoctorAppointmentsProvider.overrideWith(
              (ref) => Future.value(const <DoctorAppointmentModel>[]),
            ),
            doctorEarningsSummaryProvider.overrideWith(
              (ref) => Future.value(
                const DoctorEarningsSummary(
                  totalEarningsPaise: 1450000,
                  completedCount: 18,
                ),
              ),
            ),
            doctorEarningsChartProvider.overrideWith(
              (ref) => Future.value(const <DoctorEarningsChartPoint>[]),
            ),
            doctorPayoutSummaryProvider.overrideWith(
              (ref) => Future.value(
                const DoctorPayoutSummary(availableBalancePaise: 850000),
              ),
            ),
            doctorLocationsProvider.overrideWith(
              (ref) => Future.value(const DoctorLocationsPayload()),
            ),
          ],
          child: const MaterialApp(
            home: DoctorOverviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Aditi'), findsOneWidget);
      expect(find.text("Today's Visits"), findsOneWidget);
      expect(find.text('Monthly Earned'), findsOneWidget);
      expect(find.text('Available Payout'), findsOneWidget);
      expect(find.text('Completed Visits'), findsOneWidget);
    });
  });
}
