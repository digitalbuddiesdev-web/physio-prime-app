import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/booking/data/booking_repository.dart';
import 'package:physio_prime_app/features/booking/domain/booking_request_model.dart';
import 'package:physio_prime_app/features/booking/domain/slot_model.dart';

class _RecordingApiClient extends ApiClient {
  Map<String, dynamic>? posted;

  @override
  Future<Response<T>> post<T>(String path, {dynamic data}) async {
    posted = Map<String, dynamic>.from(data as Map);
    return Response<T>(
      data: {
        'appointment': {'id': 'apt_behavior', 'status': 'upcoming', 'paymentStatus': 'pending'},
      } as T,
      statusCode: 201,
      requestOptions: RequestOptions(path: path),
    );
  }
}

void main() {
  test('POST /appointments carries the chosen slot, mode, relation and address', () async {
    final api = _RecordingApiClient();
    final repository = BookingRepository(api);
    final slot = SlotModel.tryParse({
      'start': '09:00',
      'end': '10:00',
      'label': 'Morning',
      'available': true,
    });
    expect(slot, isNotNull);

    await repository.createAppointment(
      BookingRequest(
        doctorSlug: 'doc-test',
        categoryId: 'orthopedic',
        mode: ConsultationMode.online,
        date: '2026-11-26',
        slot: slot!.apiSlot,
        symptom: 'Back pain',
        patientName: 'Renu Sharma',
        patientPhone: '9876543210',
        patientEmail: 'renu@example.com',
        patientGender: PatientGender.female,
        patientAge: 42,
        patientRelation: PatientRelation.family,
        relationDetail: 'Mother (Renu)',
        address: const BookingAddress(text: 'Flat 4, MG Road', city: 'Nagpur', area: 'Civil Lines'),
        paymentMode: PaymentMode.prepay,
      ),
    );

    final payload = api.posted;
    expect(payload, isNotNull);
    expect(payload!['slot'], '09:00-09:45');
    expect(payload['mode'], 'online');
    expect(payload['patientRelation'], 'Mother (Renu)');
    expect(payload['address'], {
      'text': 'Flat 4, MG Road',
      'city': 'Nagpur',
      'area': 'Civil Lines',
    });
  });
}
