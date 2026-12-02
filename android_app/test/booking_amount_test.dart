import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/utils/money.dart';
import 'package:physio_prime_app/features/booking/domain/booking_response_model.dart';

void main() {
  group('Razorpay order amount parsing', () {
    test('reads documented amountPaise first', () {
      final order = RazorpayOrder.tryParse({
        'id': 'order_docs',
        'amountPaise': 79900,
        'amount': 99900,
        'currency': 'INR',
      });
      expect(order, isNotNull);
      expect(order!.amount, equals(79900));
    });

    test('falls back to legacy amount', () {
      final order = RazorpayOrder.tryParse({
        'id': 'order_legacy',
        'amount': 49900,
      });
      expect(order, isNotNull);
      expect(order!.amount, equals(49900));
      expect(order.currency, equals('INR'));
    });

    test('rejects missing or non-positive amounts', () {
      expect(RazorpayOrder.tryParse({'id': 'order_empty'}), isNull);
      expect(RazorpayOrder.tryParse({'id': 'order_zero', 'amountPaise': 0}), isNull);
    });

    test('paise converts to the correct rupee display', () {
      expect(Money.fromPaise(79900), contains('799'));
      expect(Money.fromPaise(79950), contains('799.50'));
    });
  });
}
