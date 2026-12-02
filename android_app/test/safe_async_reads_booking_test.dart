import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/features/booking/domain/booking_request_model.dart';
import 'package:physio_prime_app/features/booking/presentation/booking_slots_screen.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/doctors/providers/doctors_provider.dart';

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('BookingSlotsScreen builds when doctor detail failed', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          doctorDetailProvider('dr-test').overrideWith(
            (ref) => Future<DoctorModel>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(
          home: BookingSlotsScreen(
            doctor: BookingDoctorInfo(slug: 'dr-test', name: 'Dr Test'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(BookingSlotsScreen), findsOneWidget);
  });
}
