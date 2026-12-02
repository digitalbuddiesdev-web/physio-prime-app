class DoctorUserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final String? phone;

  const DoctorUserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
  });

  bool get isDoctor => role.toLowerCase() == 'doctor';

  factory DoctorUserModel.fromJson(Map<String, dynamic> json) {
    return DoctorUserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ??
          json['fullName']?.toString() ??
          'Physiotherapist',
      role: json['role']?.toString() ?? 'patient',
      phone: json['phone']?.toString(),
    );
  }
}
