import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/features/booking/domain/slot_model.dart';
import 'package:physio_prime_app/features/booking/presentation/booking_wizard_screen.dart';

void main() {
  group('Booking slot selection', () {
    test('no selection resolves to null instead of a silent default', () {
      expect(resolveSelectedApiSlot(null, null), isNull);
      expect(resolveSelectedApiSlot(null, ''), isNull);
    });

    test('an explicit SlotModel resolves to its API slot', () {
      final slot = SlotModel.tryParse({
        'start': '07:00',
        'end': '09:00',
        'label': 'Early Morning',
        'available': true,
      });
      expect(slot, isNotNull);
      expect(resolveSelectedApiSlot(slot, slot!.slot), equals('07:00-07:45'));
    });

    test('valid named window strings still parse through toApiSlots', () {
      expect(resolveSelectedApiSlot(null, 'Morning'), equals('09:00-09:45'));
      expect(
        resolveSelectedApiSlot(null, '9:00 AM - 12:00 PM'),
        equals('09:00-09:45'),
      );
      expect(
        resolveSelectedApiSlot(null, '15:00-15:45'),
        equals('15:00-15:45'),
      );
    });
  });
}
