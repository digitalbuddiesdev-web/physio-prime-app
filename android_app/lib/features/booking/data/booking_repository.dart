import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';
import '../domain/booking_request_model.dart';
import '../domain/booking_response_model.dart';
import '../domain/slot_model.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(ref.read(apiClientProvider));
});

/// Booking + payment-verification API calls. All errors are rethrown as
/// [ApiException] so the UI can present consistent messages.
class BookingRepository {
  final ApiClient _api;

  BookingRepository(this._api);

  /// `GET /doctors/:slug/slots?date=YYYY-MM-DD`
  Future<SlotAvailability> getSlots({required String doctorSlug, required String date}) async {
    try {
      final res = await _api.get('/doctors/${Uri.encodeComponent(doctorSlug)}/slots', queryParameters: {'date': date});
      return SlotAvailability.fromResponse(date, res.data);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// `POST /appointments`
  /// Normalizes UI window slots into 45-min `HH:MM-HH:MM` wire format and
  /// strips non-numeric category slugs so live Zod validation succeeds.
  Future<BookingCreated> createAppointment(BookingRequest request) async {
    final basePayload = Map<String, dynamic>.from(request.toJson());

    // Live backend validates `categoryId` as positive integer; omit slug strings.
    final rawCat = basePayload['categoryId']?.toString();
    final parsedCat = rawCat != null ? int.tryParse(rawCat) : null;
    if (parsedCat != null && parsedCat > 0) {
      basePayload['categoryId'] = parsedCat;
    } else {
      basePayload.remove('categoryId');
    }

    if (request.numberOfPatients > 1) {
      basePayload['guests'] = request.numberOfPatients;
    }

    final candidates = (request.candidateApiSlots != null && request.candidateApiSlots!.isNotEmpty)
        ? request.candidateApiSlots!
        : SlotModel.toApiSlots(request.slot);

    Object? lastError;
    for (var i = 0; i < candidates.length; i++) {
      final payload = <String, dynamic>{...basePayload, 'slot': candidates[i]};
      try {
        final res = await _api.post('/appointments', data: payload);
        return BookingCreated.fromResponse(res.data);
      } on DioException catch (e) {
        lastError = e;
        // If this 45-min sub-slot in the 2-3h window is already taken, try the next 45-min sub-slot.
        if (e.response?.statusCode == 409 && i < candidates.length - 1) {
          continue;
        }
        throw ApiException.from(e);
      } catch (e) {
        throw ApiException.from(e);
      }
    }
    throw ApiException.from(lastError ?? Exception('No available sub-slots in this window.'));
  }

  /// `POST /appointments/:id/verify`
  Future<PaymentVerification> verifyPayment({
    required String appointmentId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      final res = await _api.post(
        '/appointments/${Uri.encodeComponent(appointmentId)}/verify',
        data: {'razorpayPaymentId': razorpayPaymentId, 'razorpaySignature': razorpaySignature},
      );
      return PaymentVerification.fromResponse(res.data);
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
