import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/features/booking/presentation/booking_wizard_screen.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/doctors/domain/review_model.dart';

void main() {
  test('missing distance is reported as unavailable', () {
    final doctor = DoctorModel.fromJson(<String, dynamic>{'id': 'doc', 'name': 'Doc'});

    expect(doctor.distanceDisplay, 'Location unavailable');
  });

  test('doctor without fees has zero starting fee', () {
    final doctor = DoctorModel.fromJson(<String, dynamic>{
      'id': 'doc',
      'fees': <String, dynamic>{'home': 0, 'online': 0},
    });

    expect(doctor.startingFee, 0);
  });

  test('review without clinical facts does not invent them', () {
    final review = ReviewModel.fromJson(<String, dynamic>{'id': 'review'});

    expect(review.rating, 0.0);
    expect(review.verified, isFalse);
    expect(review.patientName, 'Patient');
    expect(review.treatmentName, isNull);
  });

  test('missing booking fee is shown as fee on request', () {
    expect(bookingFeeLabel(null), 'Fee on request');
    expect(bookingFeeLabel(0), 'Fee on request');
    expect(bookingFeeLabel(120000), '₹1200');
  });
}
