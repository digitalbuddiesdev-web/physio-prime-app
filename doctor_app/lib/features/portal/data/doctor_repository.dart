import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/json_utils.dart';
import '../domain/doctor_models.dart';

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  return DoctorRepository(ref.read(apiClientProvider));
});

/// Complete Live API Repository for the PhysioPrime Doctor Portal (`/api/v1/doctor/*`).
class DoctorRepository {
  final ApiClient _api;

  DoctorRepository(this._api);

  // ---------------------------------------------------------------------------
  // 1. Doctor Profile (`GET /doctor/profile`, `PATCH /doctor/profile`)
  // ---------------------------------------------------------------------------

  Future<DoctorProfileModel> getProfile() async {
    try {
      final res = await _api.get('/doctor/profile');
      final map = Json.map(res.data);
      final doc = Json.map(map?['doctor']) ?? map ?? const {};
      return DoctorProfileModel.fromJson(doc);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorProfileModel> updateProfile(Map<String, dynamic> patch) async {
    try {
      final res = await _api.patch('/doctor/profile', data: patch);
      final map = Json.map(res.data);
      final doc = Json.map(map?['doctor']) ?? map ?? const {};
      return DoctorProfileModel.fromJson(doc);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<String?> requestAccountDeletion() async {
    try {
      final res = await _api.post('/doctor/profile/deletion-request');
      final map = Json.map(res.data);
      return Json.string(map?['deletionRequestedAt']);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------------------
  // 2. Appointments & Clinical Session Workflow (`/doctor/appointments/*`)
  // ---------------------------------------------------------------------------

  Future<List<DoctorAppointmentModel>> getAppointments({
    String? date,
    String? status,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (date != null && date.isNotEmpty) query['date'] = date;
      if (status != null && status.isNotEmpty && status != 'all') {
        query['status'] = status;
      }
      final res = await _api.get('/doctor/appointments', queryParameters: query);
      final list = Json.listFromBody(res.data, const ['appointments', 'items']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorAppointmentModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorAppointmentDetailResult> getAppointmentDetail(
    String bookingId,
  ) async {
    try {
      final res = await _api.get(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}',
      );
      final map = Json.map(res.data) ?? const {};
      final aptMap = Json.map(map['appointment']) ?? map;
      final prescMap = Json.map(map['prescription']);
      return DoctorAppointmentDetailResult(
        appointment: DoctorAppointmentModel.fromJson(aptMap),
        prescription: prescMap != null
            ? DoctorPrescriptionModel.fromJson(prescMap)
            : null,
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Mark an upcoming appointment as `completed` or `no_show`.
  Future<DoctorAppointmentModel> updateAppointmentStatus(
    String bookingId,
    String status,
  ) async {
    try {
      final res = await _api.patch(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}',
        data: {'status': status},
      );
      final map = Json.map(res.data);
      final apt = Json.map(map?['appointment']) ?? map ?? const {};
      return DoctorAppointmentModel.fromJson(apt);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Send WhatsApp / SMS start or end OTP for a post-pay session.
  Future<void> sendSessionOtp(String bookingId) async {
    try {
      await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/session/send-otp',
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Start the session (requires 6-digit `otp` for post-pay bookings).
  Future<DoctorAppointmentModel> startSession(
    String bookingId, {
    String? otp,
  }) async {
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/session/start',
        data: otp != null && otp.isNotEmpty ? {'otp': otp.trim()} : const {},
      );
      final map = Json.map(res.data);
      final apt = Json.map(map?['appointment']) ?? map ?? const {};
      return DoctorAppointmentModel.fromJson(apt);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Complete the session (requires 6-digit `otp` for post-pay bookings).
  Future<DoctorAppointmentModel> completeSession(
    String bookingId, {
    String? otp,
  }) async {
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/session/complete',
        data: otp != null && otp.isNotEmpty ? {'otp': otp.trim()} : const {},
      );
      final map = Json.map(res.data);
      final apt = Json.map(map?['appointment']) ?? map ?? const {};
      return DoctorAppointmentModel.fromJson(apt);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Generate a fixed-amount Razorpay UPI QR code for post-pay clinic/home collection.
  Future<Map<String, dynamic>> generateUpiQr(String bookingId) async {
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/collect/upi',
      );
      final map = Json.map(res.data);
      return Json.map(map?['qr']) ?? map ?? const {};
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Record cash collected in person and update the doctor cash ledger.
  Future<DoctorAppointmentModel> collectCash(String bookingId) async {
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/collect/cash',
      );
      final map = Json.map(res.data);
      final apt = Json.map(map?['appointment']) ?? map ?? const {};
      return DoctorAppointmentModel.fromJson(apt);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Query available windows on a future date (`GET /doctor/slots?date=YYYY-MM-DD`).
  Future<List<DoctorSlotWindow>> getAvailableWindows(String date) async {
    try {
      final res = await _api.get(
        '/doctor/slots',
        queryParameters: {'date': date},
      );
      final list = Json.listFromBody(res.data, const ['windows']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorSlotWindow.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Reschedule an upcoming appointment (`PATCH /doctor/appointments/:id/reschedule`).
  Future<void> rescheduleAppointment({
    required String bookingId,
    required String date,
    required String windowStart,
    required String windowEnd,
  }) async {
    try {
      await _api.patch(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/reschedule',
        data: {
          'date': date,
          'windowStart': windowStart,
          'windowEnd': windowEnd,
        },
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Issue a digital prescription for a completed appointment.
  Future<DoctorPrescriptionModel> createPrescription({
    required String bookingId,
    String? diagnosis,
    required List<DoctorMedicineItem> medicines,
    String? advice,
    String? followUpDate,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (diagnosis != null && diagnosis.trim().isNotEmpty)
          'diagnosis': diagnosis.trim(),
        'medicines': medicines
            .where((m) => m.name.trim().isNotEmpty)
            .map((m) => m.toJson())
            .toList(),
        if (advice != null && advice.trim().isNotEmpty) 'advice': advice.trim(),
        if (followUpDate != null && followUpDate.trim().isNotEmpty)
          'followUpDate': followUpDate.trim(),
      };
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/prescription',
        data: payload,
      );
      final map = Json.map(res.data);
      final p = Json.map(map?['prescription']) ?? map ?? const {};
      return DoctorPrescriptionModel.fromJson(p);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Schedule 1..4 weekly follow-up sessions for a completed appointment.
  Future<List<String>> scheduleFollowUps({
    required String bookingId,
    required String date,
    required String windowStart,
    required String windowEnd,
    required int sessions,
  }) async {
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/follow-ups',
        data: {
          'date': date,
          'windowStart': windowStart,
          'windowEnd': windowEnd,
          'sessions': sessions,
        },
      );
      final map = Json.map(res.data);
      final ids = (map?['bookingIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      return ids;
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Resolves an 8x8 JaaS room string to `<appId>/<room>` (e.g. `vpaas-magic-cookie-.../APT-123456`).
  /// Passing a bare room without the tenant `appId` prefix causes 8x8.vc to reject authentication.
  static String resolveJaasRoom({
    required String jwt,
    required String room,
    String? appId,
  }) {
    if (room.contains('/')) return room;
    final resolvedAppId =
        (appId != null && appId.isNotEmpty) ? appId : _jwtSubClaim(jwt);
    if (resolvedAppId == null || resolvedAppId.isEmpty) {
      throw const ApiException(
        'The video room could not be resolved (missing JaaS app ID).',
      );
    }
    return '$resolvedAppId/$room';
  }

  static String? _jwtSubClaim(String jwt) {
    final parts = jwt.split('.');
    if (parts.length != 3) return null;
    try {
      final payload =
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final decoded = jsonDecode(payload);
      return decoded is Map ? Json.string(decoded['sub']) : null;
    } catch (_) {
      return null;
    }
  }

  /// Fetch JaaS moderator video token (`GET /doctor/appointments/:id/video-token`).
  Future<Map<String, String>> fetchVideoSession(String bookingId) async {
    try {
      final res = await _api.get(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/video-token',
      );
      final map = Json.map(res.data);
      final session =
          Json.map(map?['session']) ?? Json.map(map?['data']) ?? map ?? const {};
      final jwt = Json.string(session['jwt']) ??
          Json.string(session['token']) ??
          '';
      final rawRoom = Json.string(session['roomName']) ??
          Json.string(session['room']) ??
          '';
      final appId =
          Json.string(session['appId']) ?? Json.string(session['app_id']);
      if (jwt.isEmpty || rawRoom.isEmpty) {
        throw const ApiException('Incomplete video session token from server.');
      }
      final roomName = resolveJaasRoom(
        jwt: jwt,
        room: rawRoom,
        appId: appId,
      );
      return {'jwt': jwt, 'roomName': roomName};
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Idempotent end-of-call finalizer (`POST /doctor/appointments/:id/finalize`).
  Future<void> finalizeVideoSession(String bookingId) async {
    try {
      await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/finalize',
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------------------
  // 3. Patients & EHR (`GET /doctor/patients`, `GET /doctor/patients/:id`)
  // ---------------------------------------------------------------------------

  Future<List<DoctorPatientModel>> getPatients() async {
    try {
      final res = await _api.get('/doctor/patients');
      final list = Json.listFromBody(res.data, const ['patients', 'items']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorPatientModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorPatientDetailResult> getPatientDetail(int patientId) async {
    try {
      final res = await _api.get('/doctor/patients/$patientId');
      final map = Json.map(res.data) ?? const {};
      final patient = DoctorPatientModel.fromJson(
        Json.map(map['patient']) ?? const {},
      );
      final appts = (map['appointments'] as List?)
              ?.map(Json.map)
              .whereType<Map<String, dynamic>>()
              .map(DoctorAppointmentModel.fromJson)
              .toList() ??
          const [];
      final prescs = (map['prescriptions'] as List?)
              ?.map(Json.map)
              .whereType<Map<String, dynamic>>()
              .map(DoctorPrescriptionModel.fromJson)
              .toList() ??
          const [];
      return DoctorPatientDetailResult(
        patient: patient,
        appointments: appts,
        prescriptions: prescs,
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------------------
  // 4. Weekly Schedule & Service Locations (`/doctor/schedules`, `/doctor/locations`)
  // ---------------------------------------------------------------------------

  Future<List<DoctorScheduleWindow>> getSchedules() async {
    try {
      final res = await _api.get('/doctor/schedules');
      final list = Json.listFromBody(res.data, const ['schedules', 'windows']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorScheduleWindow.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<List<DoctorScheduleWindow>> saveSchedules(
    List<DoctorScheduleWindow> windows,
  ) async {
    try {
      final res = await _api.put(
        '/doctor/schedules',
        data: {'windows': windows.map((w) => w.toJson()).toList()},
      );
      final list = Json.listFromBody(res.data, const ['schedules', 'windows']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorScheduleWindow.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorLocationsPayload> getLocations() async {
    try {
      final res = await _api.get('/doctor/locations');
      final map = Json.map(res.data) ?? const {};
      final list = Json.listFromBody(res.data, const ['locations']);
      return DoctorLocationsPayload(
        locations: list
            .map(Json.map)
            .whereType<Map<String, dynamic>>()
            .map(DoctorServiceLocationModel.fromJson)
            .toList(),
        homeVisitsEnabled: Json.boolean(map['homeVisitsEnabled']) ?? true,
        maxRadiusKm: map['maxRadiusKm']?.toString() ?? '10',
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> updateLocationSettings({
    bool? homeVisitsEnabled,
    String? maxRadiusKm,
  }) async {
    try {
      await _api.patch(
        '/doctor/locations/settings',
        data: {
          'homeVisitsEnabled': ?homeVisitsEnabled,
          'maxRadiusKm': ?maxRadiusKm,
        },
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorServiceLocationModel> createLocation({
    required String name,
    String? address,
    String? area,
    String? city,
    String? pincode,
    String? radiusKm,
  }) async {
    try {
      final res = await _api.post(
        '/doctor/locations',
        data: {
          'name': name.trim(),
          if (address != null && address.trim().isNotEmpty)
            'address': address.trim(),
          if (area != null && area.trim().isNotEmpty) 'area': area.trim(),
          if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
          if (pincode != null && pincode.trim().isNotEmpty)
            'pincode': pincode.trim(),
          if (radiusKm != null && radiusKm.trim().isNotEmpty)
            'radiusKm': radiusKm.trim(),
        },
      );
      return DoctorServiceLocationModel.fromJson(
        Json.map(res.data) ?? const {},
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> setPrimaryLocation(int id) async {
    try {
      await _api.patch('/doctor/locations/$id/primary');
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> deleteLocation(int id) async {
    try {
      await _api.delete('/doctor/locations/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------------------
  // 5. Earnings, Payments & Payouts (`/doctor/earnings/*`, `/doctor/payments`, `/doctor/payouts/*`)
  // ---------------------------------------------------------------------------

  Future<DoctorEarningsSummary> getEarningsSummary({
    String period = 'month',
  }) async {
    try {
      final res = await _api.get(
        '/doctor/earnings/summary',
        queryParameters: {'period': period},
      );
      return DoctorEarningsSummary.fromResponse(
        Json.map(res.data) ?? const {},
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<List<DoctorEarningsChartPoint>> getEarningsChart({
    String period = 'week',
  }) async {
    try {
      final res = await _api.get(
        '/doctor/earnings/chart',
        queryParameters: {'period': period},
      );
      final list = Json.listFromBody(res.data, const ['dataPoints']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorEarningsChartPoint.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<List<DoctorPaymentRecord>> getPayments({String? status}) async {
    try {
      final res = await _api.get(
        '/doctor/payments',
        queryParameters: {
          'limit': 50,
          if (status != null && status.isNotEmpty && status != 'all')
            'status': status,
        },
      );
      final list = Json.listFromBody(res.data, const ['payments', 'items']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorPaymentRecord.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorPayoutSummary> getPayoutSummary() async {
    try {
      final res = await _api.get('/doctor/payouts/summary');
      return DoctorPayoutSummary.fromJson(Json.map(res.data) ?? const {});
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<List<DoctorPayoutModel>> getPayouts() async {
    try {
      final res = await _api.get(
        '/doctor/payouts',
        queryParameters: {'limit': 50},
      );
      final list = Json.listFromBody(res.data, const ['payouts', 'items']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorPayoutModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorPayoutModel> requestPayout({
    required int amountPaise,
    required String paymentMethod, // 'bank_transfer' | 'upi'
  }) async {
    try {
      final res = await _api.post(
        '/doctor/payouts/request',
        data: {
          'amountPaise': amountPaise,
          'paymentMethod': paymentMethod,
        },
      );
      return DoctorPayoutModel.fromJson(Json.map(res.data) ?? const {});
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------------------
  // 6. Doctor Notifications (`/doctor/notifications`)
  // ---------------------------------------------------------------------------

  Future<List<DoctorNotificationModel>> getNotifications() async {
    try {
      final res = await _api.get(
        '/doctor/notifications',
        queryParameters: {'limit': 50},
      );
      final list =
          Json.listFromBody(res.data, const ['notifications', 'items']);
      return list
          .map(Json.map)
          .whereType<Map<String, dynamic>>()
          .map(DoctorNotificationModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await _api.patch('/doctor/notifications/$id/read');
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await _api.patch('/doctor/notifications/read-all');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
