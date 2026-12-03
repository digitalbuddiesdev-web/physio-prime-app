import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/json_utils.dart';

final appointmentChatRepositoryProvider =
    Provider<AppointmentChatRepository>((ref) {
  return AppointmentChatRepository(ref.read(apiClientProvider));
});

class AppointmentChatMessage {
  final String id;
  final String appointmentId;
  final String senderRole; // 'patient' or 'doctor'
  final String senderName;
  final String text;
  final DateTime? createdAt;

  const AppointmentChatMessage({
    required this.id,
    required this.appointmentId,
    required this.senderRole,
    required this.senderName,
    required this.text,
    this.createdAt,
  });

  bool get isPatient => senderRole.toLowerCase() == 'patient';

  static AppointmentChatMessage? tryParse(
    dynamic raw, {
    String fallbackAppointmentId = '',
  }) {
    final json = Json.map(raw);
    if (json == null) return null;
    final text = Json.string(
      Json.pick(json, const ['text', 'message', 'body', 'content']),
    );
    if (text == null || text.trim().isEmpty) return null;
    return AppointmentChatMessage(
      id: Json.string(json['id']) ?? '${json.hashCode}',
      appointmentId: Json.string(
            Json.pick(json, const ['appointmentId', 'appointment_id']),
          ) ??
          fallbackAppointmentId,
      senderRole: Json.string(
            Json.pick(json, const ['senderRole', 'sender_role', 'role']),
          ) ??
          'patient',
      senderName: Json.string(
            Json.pick(json, const ['senderName', 'sender_name', 'name']),
          ) ??
          'User',
      text: text.trim(),
      createdAt: Json.dateTime(
        Json.pick(json, const ['createdAt', 'created_at', 'sentAt']),
      ),
    );
  }
}

/// Appointment-scoped chat repository.
/// Calls `GET/POST /appointments/:id/messages` on the backend API, and falls
/// back to the Supabase `appointment_messages` table if the REST endpoint
/// returns 404.
class AppointmentChatRepository {
  final ApiClient _api;

  AppointmentChatRepository(this._api);

  Future<List<AppointmentChatMessage>> fetchMessages(
    String appointmentId,
  ) async {
    try {
      final res = await _api.get(
        '/appointments/${Uri.encodeComponent(appointmentId)}/messages',
      );
      return Json.listFromBody(res.data, const ['messages', 'items', 'data'])
          .map(
            (e) => AppointmentChatMessage.tryParse(
              e,
              fallbackAppointmentId: appointmentId,
            ),
          )
          .whereType<AppointmentChatMessage>()
          .toList(growable: false);
    } catch (e) {
      final apiErr = ApiException.from(e);
      if (!apiErr.isNotFound) rethrow;
      return _fetchFromSupabase(appointmentId);
    }
  }

  Future<AppointmentChatMessage> sendMessage({
    required String appointmentId,
    required String text,
    required String senderName,
  }) async {
    final trimmed = text.trim();
    try {
      final res = await _api.post(
        '/appointments/${Uri.encodeComponent(appointmentId)}/messages',
        data: {'text': trimmed, 'message': trimmed},
      );
      final parsed = AppointmentChatMessage.tryParse(
        Json.map(res.data)?['message'] ?? res.data,
        fallbackAppointmentId: appointmentId,
      );
      if (parsed != null) return parsed;
      return AppointmentChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        appointmentId: appointmentId,
        senderRole: 'patient',
        senderName: senderName,
        text: trimmed,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      final apiErr = ApiException.from(e);
      if (!apiErr.isNotFound) rethrow;
      return _sendViaSupabase(
        appointmentId: appointmentId,
        text: trimmed,
        senderName: senderName,
      );
    }
  }

  Future<List<AppointmentChatMessage>> _fetchFromSupabase(
    String appointmentId,
  ) async {
    try {
      final rows = await Supabase.instance.client
          .from('appointment_messages')
          .select()
          .eq('appointment_id', appointmentId)
          .order('created_at', ascending: true);
      return (rows as List<dynamic>)
          .map(
            (e) => AppointmentChatMessage.tryParse(
              e,
              fallbackAppointmentId: appointmentId,
            ),
          )
          .whereType<AppointmentChatMessage>()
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

  Future<AppointmentChatMessage> _sendViaSupabase({
    required String appointmentId,
    required String text,
    required String senderName,
  }) async {
    try {
      final inserted = await Supabase.instance.client
          .from('appointment_messages')
          .insert({
            'appointment_id': appointmentId,
            'sender_role': 'patient',
            'sender_name': senderName,
            'message': text,
          })
          .select()
          .single();
      return AppointmentChatMessage.tryParse(
            inserted,
            fallbackAppointmentId: appointmentId,
          ) ??
          AppointmentChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            appointmentId: appointmentId,
            senderRole: 'patient',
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
