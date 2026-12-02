import '../../../core/utils/json_utils.dart';

class ReviewModel {
  final String id;
  final String patientName;
  final double rating;
  final String? date;
  final String comment;
  final bool verified;
  final String? treatmentName;

  const ReviewModel({
    required this.id,
    required this.patientName,
    required this.rating,
    this.date,
    required this.comment,
    this.verified = true,
    this.treatmentName,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id']?.toString() ?? '',
      patientName: Json.string(json['patientName']) ?? 'Patient',
      rating: Json.number(json['rating'])?.toDouble() ?? 0.0,
      date: json['createdAt'] != null
          ? json['createdAt'].toString().split('T').first
          : (json['date']?.toString() ?? ''),
      comment: json['comment']?.toString() ?? '',
      verified: Json.boolean(json['verified']) ?? false,
      treatmentName: Json.string(Json.pick(json, const <String>['symptom', 'treatmentName'])),
    );
  }
}
