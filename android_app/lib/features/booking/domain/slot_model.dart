import '../../../core/utils/json_utils.dart';

/// One bookable time window returned by `GET /doctors/:slug/slots`.
class SlotModel {
  /// Display + API label, e.g. `"09:00 AM - 10:00 AM"` or `"Early Morning (7:00 AM - 9:00 AM)"`.
  final String slot;
  final bool available;
  final String? label;
  final String? start;
  final String? end;
  final int maxPatients;
  final int bookedCount;

  const SlotModel({
    required this.slot,
    required this.available,
    this.label,
    this.start,
    this.end,
    this.maxPatients = 3,
    this.bookedCount = 0,
  });

  int get availableSpots => (maxPatients - bookedCount).clamp(0, 99);

  String get displayTitle => label ?? slot;

  String get timeRange {
    if (start != null && end != null) {
      return '${_formatTime(start!)} – ${_formatTime(end!)}';
    }
    return slot;
  }

  /// Canonical 45-minute `HH:MM-HH:MM` slot expected by live `POST /appointments`.
  String get apiSlot => candidateApiSlots.first;

  /// All 45-minute `HH:MM-HH:MM` sub-slots inside this window.
  List<String> get candidateApiSlots {
    if (start != null && end != null) {
      final generated = _generate45MinSlots(start!, end!);
      if (generated.isNotEmpty) return generated;
    }
    return toApiSlots(slot);
  }

  /// Converts any UI or backend slot string into one or more valid `HH:MM-HH:MM`
  /// 45-minute slot strings accepted by `POST /appointments` and `/reschedule`.
  static List<String> toApiSlots(String raw) {
    final trimmed = raw.trim();
    if (RegExp(r'^\d{2}:\d{2}-\d{2}:\d{2}$').hasMatch(trimmed)) {
      return [trimmed];
    }

    // Check 12-hour range e.g. "7:00 AM - 9:00 AM" or "09:00 AM – 10:00 AM"
    final range12 = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)\s*[-–]\s*(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (range12 != null) {
      final start24 = _to24Hour(
        int.parse(range12.group(1)!),
        int.parse(range12.group(2)!),
        range12.group(3)!,
      );
      final end24 = _to24Hour(
        int.parse(range12.group(4)!),
        int.parse(range12.group(5)!),
        range12.group(6)!,
      );
      final generated = _generate45MinSlots(start24, end24);
      if (generated.isNotEmpty) return generated;
    }

    // Named window fallbacks matching server/src/lib/slots.ts
    final lower = trimmed.toLowerCase();
    if (lower.contains('early')) return _generate45MinSlots('07:00', '09:00');
    if (lower.contains('morning')) return _generate45MinSlots('09:00', '12:00');
    if (lower.contains('afternoon')) return _generate45MinSlots('12:00', '15:00');
    if (lower.contains('evening')) return _generate45MinSlots('15:00', '18:00');
    if (lower.contains('night')) return _generate45MinSlots('18:00', '21:00');

    // Single 12-hour start e.g. "10:00 AM"
    final single12 = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false).firstMatch(trimmed);
    if (single12 != null) {
      final startMin = _minutesFrom24(
        _to24Hour(int.parse(single12.group(1)!), int.parse(single12.group(2)!), single12.group(3)!),
      );
      return ['${_minutesTo24(startMin)}-${_minutesTo24(startMin + 45)}'];
    }

    return const ['09:00-09:45'];
  }

  static String _to24Hour(int hour12, int minute, String meridiem) {
    var h = hour12 % 12;
    if (meridiem.toUpperCase() == 'PM') h += 12;
    return '${h.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static int _minutesFrom24(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]) ?? 9;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return h * 60 + m;
  }

  static String _minutesTo24(int totalMinutes) {
    final clamped = totalMinutes.clamp(0, 23 * 60 + 59);
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static List<String> _generate45MinSlots(String start24, String end24) {
    final startMin = _minutesFrom24(start24);
    final endMin = _minutesFrom24(end24);
    final slots = <String>[];
    for (var t = startMin; t + 45 <= endMin; t += 45) {
      slots.add('${_minutesTo24(t)}-${_minutesTo24(t + 45)}');
    }
    if (slots.isEmpty && endMin > startMin) {
      slots.add('${_minutesTo24(startMin)}-${_minutesTo24(startMin + 45)}');
    }
    return slots;
  }

  static String _formatTime(String time) {
    final parts = time.split(':');
    if (parts.isEmpty) return time;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? parts[1] : '00';
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:$m $period';
  }

  static SlotModel? tryParse(dynamic raw) {
    final json = Json.map(raw);
    if (json == null) return null;

    final available = Json.boolean(json['available']) ?? true;
    final label = Json.string(json['label']);
    final start = Json.string(json['start']);
    final end = Json.string(json['end']);
    final maxPatients = Json.integer(json['maxPatients']) ?? 3;
    final bookedCount = Json.integer(json['bookedCount']) ?? 0;

    String? slot = Json.string(json['slot']);
    if (slot == null || slot.isEmpty) {
      if (start != null && end != null) {
        slot = '${_formatTime(start)} - ${_formatTime(end)}';
      } else if (label != null) {
        slot = label;
      }
    }

    if (slot == null) return null;

    return SlotModel(
      slot: slot,
      available: available,
      label: label,
      start: start,
      end: end,
      maxPatients: maxPatients,
      bookedCount: bookedCount,
    );
  }

  @override
  bool operator ==(Object other) => other is SlotModel && other.slot == slot && other.available == available;

  @override
  int get hashCode => Object.hash(slot, available);
}

/// Parsed availability response for a single date.
class SlotAvailability {
  final String date;
  final List<SlotModel> windows;

  const SlotAvailability({required this.date, required this.windows});

  bool get hasAnyAvailable => windows.any((w) => w.available);

  factory SlotAvailability.fromResponse(String date, dynamic body) {
    final windows = Json.listFromBody(body, const [
      'windows',
      'slots',
    ]).map(SlotModel.tryParse).whereType<SlotModel>().toList(growable: false);
    return SlotAvailability(date: date, windows: windows);
  }
}

/// Provider key for slot lookups.
class SlotQuery {
  final String doctorSlug;
  final String date; // YYYY-MM-DD

  const SlotQuery({required this.doctorSlug, required this.date});

  @override
  bool operator ==(Object other) => other is SlotQuery && other.doctorSlug == doctorSlug && other.date == date;

  @override
  int get hashCode => Object.hash(doctorSlug, date);
}
