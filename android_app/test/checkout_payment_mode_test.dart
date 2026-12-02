import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/booking/data/booking_repository.dart';
import 'package:physio_prime_app/features/booking/domain/booking_request_model.dart';
import 'package:physio_prime_app/features/booking/domain/booking_response_model.dart';
import 'package:physio_prime_app/features/booking/providers/booking_provider.dart';
import 'package:physio_prime_app/features/payment/domain/payment_result.dart';
import 'package:physio_prime_app/features/payment/services/razorpay_service.dart';

class _StubRepository extends BookingRepository {
  _StubRepository(this.created) : super(ApiClient());

  final BookingCreated created;
  int createCalls = 0;

  @override
  Future<BookingCreated> createAppointment(BookingRequest request) async {
    createCalls++;
    return created;
  }
}

class _StubRazorpay extends RazorpayService {
  _StubRazorpay(this.result);

  final PaymentResult result;
  int openCalls = 0;
  String? contact;
  String? email;
  RazorpayOrder? openedOrder;

  @override
  Future<PaymentResult> openCheckout({
    required RazorpayOrder order,
    required String contact,
    required String email,
    String? description,
    String? customerName,
  }) async {
    openCalls++;
    this.contact = contact;
    this.email = email;
    openedOrder = order;
    return result;
  }

  @override
  void dispose() {}
}

BookingRequest _request(PaymentMode mode) => BookingRequest(
      doctorSlug: 'doc-test',
      categoryId: null,
      mode: ConsultationMode.online,
      date: '2026-11-26',
      slot: '09:00-09:45',
      symptom: 'Back pain',
      patientName: 'Renu Sharma',
      patientPhone: '9876543210',
      patientEmail: 'renu@example.com',
      patientGender: PatientGender.female,
      patientAge: 42,
      patientRelation: PatientRelation.self,
      address: null,
      paymentMode: mode,
    );

const _selection = BookingSelection(
  doctor: BookingDoctorInfo(slug: 'doc-test', name: 'Dr Test'),
  mode: ConsultationMode.online,
  date: '2026-11-26',
  slot: '09:00-09:45',
);

void main() {
  final created = BookingCreated(
    appointment: const CreatedAppointment(
      id: 'apt_pay',
      feePaise: 79900,
      status: 'upcoming',
      paymentStatus: 'pending',
    ),
    razorpayOrder: const RazorpayOrder(id: 'order_pay', amount: 79900, currency: 'INR'),
  );

  test('prepay passes the selected order and patient to Razorpay', () async {
    final repository = _StubRepository(created);
    final razorpay = _StubRazorpay(PaymentResult.cancelled());
    final controller = BookingFlowController(repository, razorpay);

    await controller.submit(_selection, _request(PaymentMode.prepay));

    expect(razorpay.openCalls, 1);
    expect(razorpay.openedOrder?.id, 'order_pay');
    expect(razorpay.contact, '9876543210');
    expect(razorpay.email, 'renu@example.com');
    expect(controller.state.phase, BookingPhase.paymentIncomplete);
    expect(repository.createCalls, 1);
  });

  test('postpay completes without opening Razorpay', () async {
    final repository = _StubRepository(created);
    final razorpay = _StubRazorpay(PaymentResult.cancelled());
    final controller = BookingFlowController(repository, razorpay);

    await controller.submit(_selection, _request(PaymentMode.postpay));

    expect(razorpay.openCalls, 0);
    expect(controller.state.phase, BookingPhase.completed);
    expect(controller.state.confirmation?.amountPaise, 79900);
  });
}
