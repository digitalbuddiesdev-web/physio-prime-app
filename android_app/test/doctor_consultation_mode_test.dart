import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/features/doctors/presentation/doctor_detail_screen.dart';

void main() {
  test('falls back to online when home visits are disabled', () {
    expect(
      resolveConsultationMode(current: 'home', homeEnabled: false, onlineEnabled: true),
      'online',
    );
  });

  test('keeps an enabled current mode', () {
    expect(
      resolveConsultationMode(current: 'home', homeEnabled: true, onlineEnabled: true),
      'home',
    );
    expect(
      resolveConsultationMode(current: 'online', homeEnabled: true, onlineEnabled: true),
      'online',
    );
  });

  test('returns no mode when the doctor offers neither', () {
    expect(
      resolveConsultationMode(current: 'home', homeEnabled: false, onlineEnabled: false),
      isNull,
    );
  });
}
