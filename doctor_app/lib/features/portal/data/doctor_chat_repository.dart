import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/json_utils.dart';

final doctorChatRepositoryProvider = Provider<DoctorChatRepository>((ref) {
  return DoctorChatRepository(ref.read(apiClientProvider));
});

class DoctorChatMessage {
  final String id;
  final String appointmentId;
  final String senderRole; // 'doctor' or 'patient'
  final String senderName;
  final String text;
  final DateTime? createdAt;

  const DoctorChatMessage({
    required this.id,
    required this.appointmentId,
    required this.senderRole,
    required this.senderName,
    required this.text,
    this.createdAt,
  });

  bool get isDoctor => senderRole.toLowerCase() == 'doctor';

  static DoctorChatMessage? tryParse(
    dynamic raw, {
    String fallbackAppointmentId = '',
  }) {
    final json = Json.map(raw);
    if (json == null) return null;
    final text = Json.string(
      Json.pick(json, const ['text', 'message', 'body', 'content']),
    );
    if (text == null || text.trim().isEmpty) return null;
    return DoctorChatMessage(
      id: Json.string(json['id']) ?? '${json.hashCode}',
      appointmentId: Json.string(
            Json.pick(json, const ['appointmentId', 'appointment_id']),
          ) ??
          fallbackAppointmentId,
      senderRole: Json.string(
            Json.pick(json, const ['senderRole', 'sender_role', 'role']),
          ) ??
          'doctor',
      senderName: Json.string(
            Json.pick(json, const ['senderName', 'sender_name', 'name']),
          ) ??
          'Doctor',
      text: text.trim(),
      createdAt: Json.dateTime(
        Json.pick(json, const ['createdAt', 'created_at', 'sentAt']),
      ),
    );
  }
}

/// Appointment-scoped chat repository for doctors.
/// Calls `GET/POST /doctor/appointments/:id/messages` on the backend API,
/// and falls back to the Supabase `appointment_messages` table on 404.
class DoctorChatRepository {
  final ApiClient _api;

  DoctorChatRepository(this._api);

  Future<List<DoctorChatMessage>> fetchMessages(String bookingId) async {
    try {
      final res = await _api.get(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/messages',
      );
      return Json.listFromBody(res.data, const ['messages', 'items', 'data'])
          .map(
            (e) => DoctorChatMessage.tryParse(
              e,
              fallbackAppointmentId: bookingId,
            ),
          )
          .whereType<DoctorChatMessage>()
          .toList(growable: false);
    } catch (e) {
      final apiErr = ApiException.from(e);
      if (!apiErr.isNotFound) rethrow;
      return _fetchFromSupabase(bookingId);
    }
  }

  Future<DoctorChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String senderName,
  }) async {
    final trimmed = text.trim();
    try {
      final res = await _api.post(
        '/doctor/appointments/${Uri.encodeComponent(bookingId)}/messages',
        data: {'text': trimmed, 'message': trimmed},
      );
      final parsed = DoctorChatMessage.tryParse(
        Json.map(res.data)?['message'] ?? res.data,
        fallbackAppointmentId: bookingId,
      );
      if (parsed != null) return parsed;
      return DoctorChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        appointmentId: bookingId,
        senderRole: 'doctor',
        senderName: senderName,
        text: trimmed,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      final apiErr = ApiException.from(e);
      if (!apiErr.isNotFound) rethrow;
      return _sendViaSupabase(
        bookingId: bookingId,
        text: trimmed,
        senderName: senderName,
      );
    }
  }

  Future<List<DoctorChatMessage>> _fetchFromSupabase(String bookingId) async {
    try {
      final rows = await Supabase.instance.client
          .from('appointment_messages')
          .select()
          .eq('appointment_id', bookingId)
          .order('created_at', ascending: true);
      return (rows as List<dynamic>)
          .map(
            (e) => DoctorChatMessage.tryParse(
              e,
              fallbackAppointmentId: bookingId,
            ),
          )
          .whereType<DoctorChatMessage>()
          .toList(growable: false);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' || e.code == '42P01') {
        throw const ApiException(
          'Appointment chat is being enabled on the server. Please check back shortly.',
          statusCode: 503,
        );
      }
      throw ApiException(e.message);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DoctorChatMessage> _sendViaSupabase({
    required String bookingId,
    required String text,
    required String senderName,
  }) async {
    try {
      final inserted = await Supabase.instance.client
          .from('appointment_messages')
          .insert({
            'appointment_id': bookingId,
            'sender_role': 'doctor',
            'sender_name': senderName,
            'message': text,
          })
          .select()
          .single();
      return DoctorChatMessage.tryParse(
            inserted,
            fallbackAppointmentId: bookingId,
          ) ??
          DoctorChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            appointmentId: bookingId,
            senderRole: 'doctor',
            senderName: senderName,
            text: text,
            createdAt: DateTime.now(),
          );
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' || e.code == '42P01') {
        throw const ApiException(
          'Appointment chat is being enabled on the server. Please check back shortly.',
          statusCode: 503,
        );
      }
      throw ApiException(e.message);
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
