import '../../../core/constants/api_constants.dart';
import '../../../core/utils/json_utils.dart';

// =============================================================================
// 1. DOCTOR PROFILE & PAYOUT DETAILS (`GET /doctor/profile`, `PATCH /doctor/profile`)
// =============================================================================

class DoctorExperienceEntry {
  final String role;
  final String institution;
  final String period;

  const DoctorExperienceEntry({
    required this.role,
    required this.institution,
    required this.period,
  });

  factory DoctorExperienceEntry.fromJson(dynamic raw) {
    final map = Json.map(raw);
    if (map == null) {
      return DoctorExperienceEntry(
        role: raw?.toString() ?? '',
        institution: '',
        period: '',
      );
    }
    return DoctorExperienceEntry(
      role: Json.string(map['role']) ?? '',
      institution: Json.string(map['institution']) ?? '',
      period: Json.string(map['period']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'role': role,
        'institution': institution,
        'period': period,
      };
}

class DoctorBankDetails {
  final String? holder;
  final String? accountNumber;
  final String? ifsc;

  const DoctorBankDetails({this.holder, this.accountNumber, this.ifsc});

  factory DoctorBankDetails.fromJson(dynamic raw) {
    final map = Json.map(raw);
    if (map == null) return const DoctorBankDetails();
    return DoctorBankDetails(
      holder: Json.string(map['holder']),
      accountNumber: Json.string(map['accountNumber']),
      ifsc: Json.string(map['ifsc']),
    );
  }

  Map<String, dynamic> toJson() => {
        'holder': holder,
        'accountNumber': accountNumber,
        'ifsc': ifsc,
      };
}

class DoctorPayoutDetails {
  final String? upiId;
  final DoctorBankDetails? bank;

  const DoctorPayoutDetails({this.upiId, this.bank});

  factory DoctorPayoutDetails.fromJson(dynamic raw) {
    final map = Json.map(raw);
    if (map == null) return const DoctorPayoutDetails();
    return DoctorPayoutDetails(
      upiId: Json.string(map['upiId']),
      bank: map['bank'] != null ? DoctorBankDetails.fromJson(map['bank']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'upiId': upiId,
        if (bank != null) 'bank': bank!.toJson(),
      };
}

class DoctorProfileModel {
  final int id;
  final String name;
  final String title;
  final String specialty;
  final String slug;
  final String? photo;
  final double rating;
  final int reviewCount;
  final int experienceYears;
  final int patientsTreated;
  final List<String> languages;
  final bool verified;
  final bool featured;
  final bool listed;
  final bool profileComplete;
  final List<String> missingFields;
  final String? gender;
  final String bio;
  final List<String> education;
  final List<DoctorExperienceEntry> experience;
  final String? registrationNumber;
  final String? registrationCouncil;
  final List<String> expertise;
  final List<String> treatments;
  final String? phone;
  final String? designation;
  final String? employeeId;
  final String? department;
  final Map<String, dynamic>? address;
  final bool onlineVisitsEnabled;
  final bool clinicVisitsEnabled;
  final String? clinicNumber;
  final DoctorPayoutDetails payoutDetails;
  final String? deletionRequestedAt;

  const DoctorProfileModel({
    required this.id,
    required this.name,
    required this.title,
    required this.specialty,
    required this.slug,
    this.photo,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.experienceYears = 0,
    this.patientsTreated = 0,
    this.languages = const [],
    this.verified = false,
    this.featured = false,
    this.listed = true,
    this.profileComplete = true,
    this.missingFields = const [],
    this.gender,
    this.bio = '',
    this.education = const [],
    this.experience = const [],
    this.registrationNumber,
    this.registrationCouncil,
    this.expertise = const [],
    this.treatments = const [],
    this.phone,
    this.designation,
    this.employeeId,
    this.department,
    this.address,
    this.onlineVisitsEnabled = true,
    this.clinicVisitsEnabled = false,
    this.clinicNumber,
    this.payoutDetails = const DoctorPayoutDetails(),
    this.deletionRequestedAt,
  });

  factory DoctorProfileModel.fromJson(Map<String, dynamic> json) {
    final reg = Json.map(json['registration']);
    return DoctorProfileModel(
      id: Json.integer(json['id']) ?? 0,
      name: Json.string(json['name']) ?? 'Doctor',
      title: Json.string(json['title']) ?? 'Consultant Physiotherapist',
      specialty: Json.string(json['specialty']) ?? 'Physiotherapy',
      slug: Json.string(json['slug']) ?? '',
      photo: ApiConstants.resolveMediaUrl(Json.string(json['photo'])),
      rating: (Json.number(json['rating']) ?? 0).toDouble(),
      reviewCount: Json.integer(json['reviewCount']) ?? 0,
      experienceYears: Json.integer(json['experienceYears']) ?? 0,
      patientsTreated: Json.integer(json['patientsTreated']) ?? 0,
      languages: (json['languages'] as List?)
              ?.map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toList() ??
          const [],
      verified: Json.boolean(json['verified']) ?? false,
      featured: Json.boolean(json['featured']) ?? false,
      listed: Json.boolean(json['listed']) ?? true,
      profileComplete: Json.boolean(json['profileComplete']) ?? true,
      missingFields: (json['missingFields'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      gender: Json.string(json['gender']),
      bio: Json.string(json['bio']) ?? '',
      education: (json['education'] as List?)
              ?.map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toList() ??
          const [],
      experience: (json['experience'] as List?)
              ?.map(DoctorExperienceEntry.fromJson)
              .toList() ??
          const [],
      registrationNumber: Json.string(reg?['number']),
      registrationCouncil: Json.string(reg?['council']),
      expertise: (json['expertise'] as List?)
              ?.map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toList() ??
          const [],
      treatments: (json['treatments'] as List?)
              ?.map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toList() ??
          const [],
      phone: Json.string(json['phone']),
      designation: Json.string(json['designation']),
      employeeId: Json.string(json['employeeId']),
      department: Json.string(json['department']),
      address: Json.map(json['address']),
      onlineVisitsEnabled: Json.boolean(json['onlineVisitsEnabled']) ?? true,
      clinicVisitsEnabled: Json.boolean(json['clinicVisitsEnabled']) ?? false,
      clinicNumber: Json.string(json['clinicNumber']),
      payoutDetails: DoctorPayoutDetails.fromJson(json['payoutDetails']),
      deletionRequestedAt: Json.string(json['deletionRequestedAt']),
    );
  }
}

// =============================================================================
// 2. DOCTOR APPOINTMENTS & PRESCRIPTIONS (`/doctor/appointments/*`)
// =============================================================================

class DoctorMedicineItem {
  final String name;
  final String dosage;
  final String frequency;
  final String duration;

  const DoctorMedicineItem({
    required this.name,
    this.dosage = '',
    this.frequency = '',
    this.duration = '',
  });

  factory DoctorMedicineItem.fromJson(dynamic raw) {
    final map = Json.map(raw) ?? const {};
    return DoctorMedicineItem(
      name: Json.string(map['name']) ?? '',
      dosage: Json.string(map['dosage']) ?? '',
      frequency: Json.string(map['frequency']) ?? '',
      duration: Json.string(map['duration']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'dosage': dosage.trim(),
        'frequency': frequency.trim(),
        'duration': duration.trim(),
      };
}

class DoctorPrescriptionModel {
  final int id;
  final int? appointmentId;
  final String? diagnosis;
  final List<DoctorMedicineItem> medicines;
  final String? advice;
  final String? followUpDate;
  final String? date;
  final DateTime? createdAt;

  const DoctorPrescriptionModel({
    required this.id,
    this.appointmentId,
    this.diagnosis,
    this.medicines = const [],
    this.advice,
    this.followUpDate,
    this.date,
    this.createdAt,
  });

  factory DoctorPrescriptionModel.fromJson(Map<String, dynamic> json) {
    return DoctorPrescriptionModel(
      id: Json.integer(json['id']) ?? 0,
      appointmentId: Json.integer(json['appointmentId']),
      diagnosis: Json.string(json['diagnosis']),
      medicines: (json['medicines'] as List?)
              ?.map(DoctorMedicineItem.fromJson)
              .where((m) => m.name.isNotEmpty)
              .toList() ??
          const [],
      advice: Json.string(json['advice']),
      followUpDate: Json.string(json['followUpDate']),
      date: Json.string(json['date']),
      createdAt: Json.dateTime(json['createdAt']),
    );
  }
}

class DoctorAppointmentModel {
  final String id; // bookingId (e.g. APT-123456)
  final String bookingId;
  final int? patientId;
  final String mode; // 'home' | 'online'
  final String date; // YYYY-MM-DD
  final String timeSlot; // HH:MM-HH:MM
  final String status; // 'upcoming' | 'completed' | 'cancelled' | 'no_show'
  final String? symptom;
  final int feePaise;
  final String paymentStatus; // 'pending' | 'paid' | 'refunded' | 'failed'
  final String paymentMode; // 'prepay' | 'postpay'
  final String? paymentMethod;
  final DateTime? sessionStartedAt;
  final DateTime? sessionCompletedAt;
  final String patientName;
  final String? patientPhone;
  final String? patientRelation;
  final Map<String, dynamic>? address;
  final String? cancellationReason;
  final bool videoJoinable;
  final DateTime? createdAt;

  const DoctorAppointmentModel({
    required this.id,
    required this.bookingId,
    this.patientId,
    required this.mode,
    required this.date,
    required this.timeSlot,
    required this.status,
    this.symptom,
    required this.feePaise,
    required this.paymentStatus,
    this.paymentMode = 'prepay',
    this.paymentMethod,
    this.sessionStartedAt,
    this.sessionCompletedAt,
    required this.patientName,
    this.patientPhone,
    this.patientRelation,
    this.address,
    this.cancellationReason,
    this.videoJoinable = false,
    this.createdAt,
  });

  bool get isUpcoming => status == 'upcoming';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isNoShow => status == 'no_show';
  bool get isOnline => mode == 'online';
  bool get isHomeVisit => mode == 'home';
  bool get isPostpay => paymentMode == 'postpay';
  bool get isPaid => paymentStatus == 'paid';
  bool get isSessionStarted => sessionStartedAt != null;
  bool get isSessionCompleted => sessionCompletedAt != null;

  String get formattedAddress {
    if (address == null) return '';
    final parts = [
      address!['text'] ?? address!['street'],
      address!['area'],
      address!['city'],
      address!['pincode'],
    ]
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  factory DoctorAppointmentModel.fromJson(Map<String, dynamic> json) {
    final bookingId =
        Json.string(json['bookingId']) ?? Json.string(json['id']) ?? '';
    return DoctorAppointmentModel(
      id: bookingId,
      bookingId: bookingId,
      patientId: Json.integer(json['patientId']),
      mode: (Json.string(json['mode']) ?? 'home').toLowerCase(),
      date: Json.string(json['date']) ?? '',
      timeSlot:
          Json.string(json['timeSlot']) ?? Json.string(json['slot']) ?? '',
      status: (Json.string(json['status']) ?? 'upcoming').toLowerCase(),
      symptom: Json.string(json['symptom']),
      feePaise: Json.integer(json['feePaise']) ?? 0,
      paymentStatus:
          (Json.string(json['paymentStatus']) ?? 'pending').toLowerCase(),
      paymentMode:
          (Json.string(json['paymentMode']) ?? 'prepay').toLowerCase(),
      paymentMethod: Json.string(json['paymentMethod']),
      sessionStartedAt: Json.dateTime(json['sessionStartedAt']),
      sessionCompletedAt: Json.dateTime(json['sessionCompletedAt']),
      patientName: Json.string(json['patientName']) ?? 'Patient',
      patientPhone: Json.string(json['patientPhone']),
      patientRelation: Json.string(json['patientRelation']),
      address: Json.map(json['address']),
      cancellationReason: Json.string(json['cancellationReason']),
      videoJoinable: Json.boolean(json['videoJoinable']) ?? false,
      createdAt: Json.dateTime(json['createdAt']),
    );
  }
}

class DoctorAppointmentDetailResult {
  final DoctorAppointmentModel appointment;
  final DoctorPrescriptionModel? prescription;

  const DoctorAppointmentDetailResult({
    required this.appointment,
    this.prescription,
  });
}

class DoctorSlotWindow {
  final String start;
  final String end;
  final List<String> slots;
  final int capacity;
  final int booked;

  const DoctorSlotWindow({
    required this.start,
    required this.end,
    this.slots = const [],
    this.capacity = 1,
    this.booked = 0,
  });

  bool get hasFreeSlot => slots.isNotEmpty || booked < capacity;

  factory DoctorSlotWindow.fromJson(Map<String, dynamic> json) {
    return DoctorSlotWindow(
      start: Json.string(json['start']) ?? '09:00',
      end: Json.string(json['end']) ?? '12:00',
      slots: (json['slots'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      capacity: Json.integer(json['capacity']) ?? 1,
      booked: Json.integer(json['booked']) ?? 0,
    );
  }
}

// =============================================================================
// 3. PATIENTS & EHR (`/doctor/patients`, `/doctor/patients/:id`)
// =============================================================================

class DoctorPatientModel {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? gender;
  final int? age;
  final String? weight;
  final String? height;
  final int visitCount;
  final String? lastVisit;
  final Map<String, dynamic>? address;

  const DoctorPatientModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.gender,
    this.age,
    this.weight,
    this.height,
    this.visitCount = 0,
    this.lastVisit,
    this.address,
  });

  factory DoctorPatientModel.fromJson(Map<String, dynamic> json) {
    return DoctorPatientModel(
      id: Json.integer(json['id']) ?? 0,
      name: Json.string(json['name']) ?? 'Patient',
      email: Json.string(json['email']) ?? '',
      phone: Json.string(json['phone']),
      gender: Json.string(json['gender']),
      age: Json.integer(json['age']),
      weight: json['weight']?.toString(),
      height: json['height']?.toString(),
      visitCount: Json.integer(json['visitCount']) ?? 0,
      lastVisit: Json.string(json['lastVisit']),
      address: Json.map(json['address']),
    );
  }
}

class DoctorPatientDetailResult {
  final DoctorPatientModel patient;
  final List<DoctorAppointmentModel> appointments;
  final List<DoctorPrescriptionModel> prescriptions;

  const DoctorPatientDetailResult({
    required this.patient,
    required this.appointments,
    required this.prescriptions,
  });
}

// =============================================================================
// 4. SCHEDULE & LOCATIONS (`/doctor/schedules`, `/doctor/locations`)
// =============================================================================

class DoctorScheduleWindow {
  final int? id;
  final int dayOfWeek; // 0 = Sunday .. 6 = Saturday
  final String windowStart; // HH:MM
  final String windowEnd; // HH:MM
  final int maxPatients; // 1..3
  final bool active;

  const DoctorScheduleWindow({
    this.id,
    required this.dayOfWeek,
    required this.windowStart,
    required this.windowEnd,
    this.maxPatients = 1,
    this.active = true,
  });

  DoctorScheduleWindow copyWith({
    int? dayOfWeek,
    String? windowStart,
    String? windowEnd,
    int? maxPatients,
    bool? active,
  }) {
    return DoctorScheduleWindow(
      id: id,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      windowStart: windowStart ?? this.windowStart,
      windowEnd: windowEnd ?? this.windowEnd,
      maxPatients: maxPatients ?? this.maxPatients,
      active: active ?? this.active,
    );
  }

  factory DoctorScheduleWindow.fromJson(Map<String, dynamic> json) {
    final rawStart = Json.string(json['windowStart']) ?? '09:00';
    final rawEnd = Json.string(json['windowEnd']) ?? '12:00';
    return DoctorScheduleWindow(
      id: Json.integer(json['id']),
      dayOfWeek: Json.integer(json['dayOfWeek']) ?? 1,
      windowStart: rawStart.length >= 5 ? rawStart.substring(0, 5) : rawStart,
      windowEnd: rawEnd.length >= 5 ? rawEnd.substring(0, 5) : rawEnd,
      maxPatients: (Json.integer(json['maxPatients']) ?? 1).clamp(1, 3),
      active: Json.boolean(json['active']) ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'dayOfWeek': dayOfWeek,
        'windowStart': windowStart,
        'windowEnd': windowEnd,
        'maxPatients': maxPatients,
        'active': active,
      };
}

class DoctorServiceLocationModel {
  final int id;
  final String name;
  final String? address;
  final String? area;
  final String? city;
  final String? state;
  final String? pincode;
  final String radiusKm;
  final bool isPrimary;
  final bool active;

  const DoctorServiceLocationModel({
    required this.id,
    required this.name,
    this.address,
    this.area,
    this.city,
    this.state,
    this.pincode,
    this.radiusKm = '10',
    this.isPrimary = false,
    this.active = true,
  });

  factory DoctorServiceLocationModel.fromJson(Map<String, dynamic> json) {
    return DoctorServiceLocationModel(
      id: Json.integer(json['id']) ?? 0,
      name: Json.string(json['name']) ?? 'Clinic Location',
      address: Json.string(json['address']),
      area: Json.string(json['area']),
      city: Json.string(json['city']),
      state: Json.string(json['state']),
      pincode: Json.string(json['pincode']),
      radiusKm: json['radiusKm']?.toString() ?? '10',
      isPrimary: Json.boolean(json['isPrimary']) ?? false,
      active: Json.boolean(json['active']) ?? true,
    );
  }
}

class DoctorLocationsPayload {
  final List<DoctorServiceLocationModel> locations;
  final bool homeVisitsEnabled;
  final String maxRadiusKm;

  const DoctorLocationsPayload({
    this.locations = const [],
    this.homeVisitsEnabled = true,
    this.maxRadiusKm = '10',
  });
}

// =============================================================================
// 5. EARNINGS, PAYMENTS & PAYOUTS (`/doctor/earnings/*`, `/doctor/payments`, `/doctor/payouts/*`)
// =============================================================================

class DoctorEarningsSummary {
  final int totalEarningsPaise;
  final int paidEarningsPaise;
  final int pendingEarningsPaise;
  final int netEarningsPaise;
  final int refundTotalPaise;
  final int appointmentCount;
  final int completedCount;
  final int cancelledCount;
  final int noShowCount;
  final int previousPeriodEarningsPaise;
  final double percentChange;

  const DoctorEarningsSummary({
    this.totalEarningsPaise = 0,
    this.paidEarningsPaise = 0,
    this.pendingEarningsPaise = 0,
    this.netEarningsPaise = 0,
    this.refundTotalPaise = 0,
    this.appointmentCount = 0,
    this.completedCount = 0,
    this.cancelledCount = 0,
    this.noShowCount = 0,
    this.previousPeriodEarningsPaise = 0,
    this.percentChange = 0,
  });

  factory DoctorEarningsSummary.fromResponse(Map<String, dynamic> body) {
    final s = Json.map(body['summary']) ?? body;
    final c = Json.map(body['comparison']) ?? const {};
    return DoctorEarningsSummary(
      totalEarningsPaise: Json.integer(s['totalEarningsPaise']) ?? 0,
      paidEarningsPaise: Json.integer(s['paidEarningsPaise']) ?? 0,
      pendingEarningsPaise: Json.integer(s['pendingEarningsPaise']) ?? 0,
      netEarningsPaise: Json.integer(s['netEarningsPaise']) ?? 0,
      refundTotalPaise: Json.integer(s['refundTotalPaise']) ?? 0,
      appointmentCount: Json.integer(s['appointmentCount']) ?? 0,
      completedCount: Json.integer(s['completedCount']) ?? 0,
      cancelledCount: Json.integer(s['cancelledCount']) ?? 0,
      noShowCount: Json.integer(s['noShowCount']) ?? 0,
      previousPeriodEarningsPaise:
          Json.integer(c['previousPeriodEarningsPaise']) ?? 0,
      percentChange: (Json.number(c['percentChange']) ?? 0).toDouble(),
    );
  }
}

class DoctorEarningsChartPoint {
  final String date;
  final int earningsPaise;
  final int appointments;

  const DoctorEarningsChartPoint({
    required this.date,
    required this.earningsPaise,
    this.appointments = 0,
  });

  factory DoctorEarningsChartPoint.fromJson(Map<String, dynamic> json) {
    return DoctorEarningsChartPoint(
      date: Json.string(json['date']) ?? '',
      earningsPaise: Json.integer(json['earningsPaise']) ?? 0,
      appointments: Json.integer(json['appointments']) ?? 0,
    );
  }
}

class DoctorPaymentRecord {
  final String bookingId;
  final String patientName;
  final String mode;
  final String date;
  final int feePaise;
  final String paymentStatus;
  final String? razorpayPaymentId;
  final DateTime? createdAt;

  const DoctorPaymentRecord({
    required this.bookingId,
    required this.patientName,
    required this.mode,
    required this.date,
    required this.feePaise,
    required this.paymentStatus,
    this.razorpayPaymentId,
    this.createdAt,
  });

  factory DoctorPaymentRecord.fromJson(Map<String, dynamic> json) {
    return DoctorPaymentRecord(
      bookingId: Json.string(json['bookingId']) ?? '',
      patientName: Json.string(json['patientName']) ?? 'Patient',
      mode: Json.string(json['mode']) ?? 'home',
      date: Json.string(json['date']) ?? '',
      feePaise: Json.integer(json['feePaise']) ?? 0,
      paymentStatus:
          (Json.string(json['paymentStatus']) ?? 'pending').toLowerCase(),
      razorpayPaymentId: Json.string(json['razorpayPaymentId']),
      createdAt: Json.dateTime(json['createdAt']),
    );
  }
}

class DoctorPayoutSummary {
  final int availableBalancePaise;
  final int pendingPayoutPaise;
  final int totalPaidPaise;
  final String? lastPayoutDate;

  const DoctorPayoutSummary({
    this.availableBalancePaise = 0,
    this.pendingPayoutPaise = 0,
    this.totalPaidPaise = 0,
    this.lastPayoutDate,
  });

  factory DoctorPayoutSummary.fromJson(Map<String, dynamic> json) {
    return DoctorPayoutSummary(
      availableBalancePaise: Json.integer(json['availableBalancePaise']) ?? 0,
      pendingPayoutPaise: Json.integer(json['pendingPayoutPaise']) ?? 0,
      totalPaidPaise: Json.integer(json['totalPaidPaise']) ?? 0,
      lastPayoutDate: Json.string(json['lastPayoutDate']),
    );
  }
}

class DoctorPayoutModel {
  final int id;
  final int amountPaise;
  final String status; // 'pending' | 'processing' | 'completed' | 'failed'
  final String? paymentMethod; // 'bank_transfer' | 'upi'
  final String? transactionId;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? processedAt;

  const DoctorPayoutModel({
    required this.id,
    required this.amountPaise,
    required this.status,
    this.paymentMethod,
    this.transactionId,
    this.notes,
    this.createdAt,
    this.processedAt,
  });

  factory DoctorPayoutModel.fromJson(Map<String, dynamic> json) {
    return DoctorPayoutModel(
      id: Json.integer(json['id']) ?? 0,
      amountPaise: Json.integer(json['amountPaise']) ?? 0,
      status: (Json.string(json['status']) ?? 'pending').toLowerCase(),
      paymentMethod: Json.string(json['paymentMethod']),
      transactionId: Json.string(json['transactionId']),
      notes: Json.string(json['notes']),
      createdAt: Json.dateTime(json['createdAt']),
      processedAt: Json.dateTime(json['processedAt']),
    );
  }
}

// =============================================================================
// 6. NOTIFICATIONS (`/doctor/notifications`)
// =============================================================================

class DoctorNotificationModel {
  final int id;
  final String type;
  final String title;
  final String? body;
  final String? link;
  final bool read;
  final DateTime? createdAt;

  const DoctorNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.link,
    this.read = false,
    this.createdAt,
  });

  DoctorNotificationModel copyWith({bool? read}) {
    return DoctorNotificationModel(
      id: id,
      type: type,
      title: title,
      body: body,
      link: link,
      read: read ?? this.read,
      createdAt: createdAt,
    );
  }

  factory DoctorNotificationModel.fromJson(Map<String, dynamic> json) {
    return DoctorNotificationModel(
      id: Json.integer(json['id']) ?? 0,
      type: Json.string(json['type']) ?? 'info',
      title: Json.string(json['title']) ?? 'Notification',
      body: Json.string(json['body']),
      link: Json.string(json['link']),
      read: Json.boolean(json['read']) ?? false,
      createdAt: Json.dateTime(json['createdAt']),
    );
  }
}
