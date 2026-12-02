import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/booking/domain/booking_response_model.dart';

AppointmentModel? parseAppointment(Map<String, dynamic> extra) => AppointmentModel.tryParse({
      'id': 'apt_video',
      'doctor': {'name': 'Dr Test'},
      'mode': 'online',
      'status': 'confirmed',
      ...extra,
    });

void main() {
  group('Video call gate', () {
    test('blocks when the backend join flag is missing or false', () {
      final missing = parseAppointment({});
      expect(missing, isNotNull);
      expect(missing!.videoJoinable, isFalse);
      expect(missing.canJoinVideo, isFalse);

      final denied = parseAppointment({'videoJoinable': false, 'canJoinVideo': false});
      expect(denied!.canJoinVideo, isFalse);
    });

    test('blocks when appointment state is no longer upcoming', () {
      for (final status in ['completed', 'cancelled']) {
        final appointment = parseAppointment({'status': status, 'videoJoinable': true});
        expect(appointment!.canJoinVideo, isFalse, reason: '$status must not expose the join button');
      }
    });

    test('blocks when the consultation is not online', () {
      final appointment = parseAppointment({'mode': 'home', 'videoJoinable': true});
      expect(appointment!.canJoinVideo, isFalse);
    });

    test('opens only for an online upcoming appointment explicitly marked joinable', () {
      final appointment = parseAppointment({'videoJoinable': true});
      expect(appointment!.canJoinVideo, isTrue);
    });

    test('payment verification stays false without an explicit success', () {
      expect(PaymentVerification.fromResponse({'paymentStatus': 'paid'}).success, isFalse);
      expect(PaymentVerification.fromResponse({'success': true, 'paymentStatus': 'paid'}).success, isTrue);
    });
  });
}
