import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/constants/api_constants.dart';
import 'package:physio_prime_app/core/utils/ist_time.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/booking/domain/booking_request_model.dart';
import 'package:physio_prime_app/features/booking/domain/booking_response_model.dart';
import 'package:physio_prime_app/features/booking/domain/slot_model.dart';
import 'package:physio_prime_app/features/telehealth/services/jaas_video_service.dart';

void main() {
  group('Live PhysioPrime API Contract Parity Tests', () {
    test('ApiConstants.resolveMediaUrl resolves relative website media paths', () {
      expect(
        ApiConstants.resolveMediaUrl('/images/symptoms/back-pain.jpg'),
        equals('https://www.physio-prime.in/images/symptoms/back-pain.jpg'),
      );
      expect(
        ApiConstants.resolveMediaUrl('https://usrgvhubmbnyvxocjpga.supabase.co/storage/v1/object/public/media/x.webp'),
        equals('https://usrgvhubmbnyvxocjpga.supabase.co/storage/v1/object/public/media/x.webp'),
      );
      expect(ApiConstants.resolveMediaUrl(''), isNull);
    });

    test('SlotModel converts live window ranges into 45-min HH:MM-HH:MM backend slots', () {
      final parsed = SlotModel.tryParse({
        'start': '07:00',
        'end': '09:00',
        'label': 'Early Morning',
        'maxPatients': 3,
        'bookedCount': 0,
        'available': true,
      });
      expect(parsed, isNotNull);
      expect(parsed!.apiSlot, equals('07:00-07:45'));
      expect(parsed.candidateApiSlots, equals(['07:00-07:45', '07:45-08:30']));
      expect(
        SlotModel.toApiSlots('9:00 AM - 12:00 PM'),
        equals(['09:00-09:45', '09:45-10:30', '10:30-11:15', '11:15-12:00']),
      );
      expect(SlotModel.toApiSlots('09:00-09:45'), equals(['09:00-09:45']));
    });

    test('IstTime.slotStart parses 24-hour backend slot wire format', () {
      final dt = IstTime.slotStart(DateTime(2026, 11, 25), '15:00-15:45');
      expect(dt, isNotNull);
      expect(dt!.hour, equals(15));
      expect(dt.minute, equals(0));
    });

    test('PaymentVerification handles live nested appointment paid response and strict bare payloads', () {
      final liveVerified = PaymentVerification.fromResponse({
        'appointment': {
          'id': 'appt_live_1',
          'status': 'upcoming',
          'paymentStatus': 'paid',
        },
      });
      expect(liveVerified.success, isTrue);
      expect(liveVerified.paymentStatus, equals('paid'));

      final bareUntrusted = PaymentVerification.fromResponse({'paymentStatus': 'paid'});
      expect(bareUntrusted.success, isFalse);

      final explicitSuccess = PaymentVerification.fromResponse({
        'success': true,
        'paymentStatus': 'paid',
      });
      expect(explicitSuccess.success, isTrue);
    });

    test('UserModel parses Postgres jsonb address map cleanly without "{}"', () {
      final emptyMapUser = UserModel.fromJson({
        'id': 'u1',
        'email': 'patient@example.com',
        'name': 'Rohan Patil',
        'address': <String, dynamic>{},
      });
      expect(emptyMapUser.address, isNull);

      final fullAddressUser = UserModel.fromJson({
        'id': 'u2',
        'email': 'patient2@example.com',
        'name': 'Rohan Patil',
        'address': {
          'text': 'Plot 42, Civil Lines',
          'city': 'Nagpur',
          'area': 'Civil Lines',
        },
      });
      expect(fullAddressUser.address, equals('Plot 42, Civil Lines'));
      expect(fullAddressUser.city, equals('Nagpur'));
      expect(fullAddressUser.area, equals('Civil Lines'));
    });

    test('BookingRequest serializes relationDetail when booking for someone else', () {
      const req = BookingRequest(
        doctorSlug: 'dr-pritam-rathod-10',
        categoryId: '1',
        mode: ConsultationMode.home,
        date: '2026-11-25',
        slot: '09:00-09:45',
        symptom: 'Back Pain',
        patientName: 'Suresh Patil',
        patientPhone: '9876543210',
        patientEmail: 'rohan@example.com',
        patientGender: PatientGender.male,
        patientAge: 62,
        patientRelation: PatientRelation.family,
        relationDetail: 'Father',
        address: BookingAddress(text: 'Plot 12', city: 'Nagpur', area: 'Dharampeth'),
        paymentMode: PaymentMode.postpay,
      );
      expect(req.toJson()['patientRelation'], equals('Father'));
    });

    test('VideoToken parses live { session: { appId, room, jwt, url } } JaaS payload', () {
      final token = VideoToken.fromResponse({
        'session': {
          'appId': 'vpaas-magic-cookie-live123',
          'room': 'APT-654321',
          'jwt': 'hdr.eyJzdWIiOiJ2cGFhcy1tYWdpYy1jb29raWUtbGl2ZTEyMyJ9.sig',
          'url': 'https://8x8.vc/vpaas-magic-cookie-live123/APT-654321?jwt=abc',
        },
      });
      expect(token.token, startsWith('hdr.'));
      expect(token.roomName, equals('vpaas-magic-cookie-live123/APT-654321'));
      expect(
        JaasVideoService.resolveRoom(token),
        equals('vpaas-magic-cookie-live123/APT-654321'),
      );
    });

    test('AppointmentModel parses live timeSlot field when slot is absent', () {
      final apt = AppointmentModel.tryParse({
        'id': 'APT-654321',
        'doctor': {'name': 'Dr. Aditi', 'slug': 'dr-aditi'},
        'mode': 'online',
        'date': '2026-12-02',
        'timeSlot': '17:00-17:45',
        'status': 'upcoming',
        'paymentStatus': 'paid',
        'videoJoinable': true,
      });
      expect(apt, isNotNull);
      expect(apt!.slot, equals('17:00-17:45'));
      expect(apt.canJoinVideo, isTrue);
    });
  });
}
