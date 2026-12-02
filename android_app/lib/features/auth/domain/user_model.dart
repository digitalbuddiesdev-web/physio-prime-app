class UserModel {
  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String? role;
  final String? gender;
  final String? dateOfBirth;
  final String? weight;
  final String? height;
  final String? address;
  final String? city;
  final String? area;
  final Map<String, dynamic>? addressMap;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    this.role,
    this.gender,
    this.dateOfBirth,
    this.weight,
    this.height,
    this.address,
    this.city,
    this.area,
    this.addressMap,
    this.createdAt,
  });

  static (String?, String?, String?, Map<String, dynamic>?) _parseAddress(dynamic raw) {
    if (raw == null) return (null, null, null, null);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final text = (map['text'] ?? map['address'] ?? map['line1'])?.toString().trim();
      final city = map['city']?.toString().trim();
      final area = map['area']?.toString().trim();
      final cleanText = (text != null && text.isNotEmpty) ? text : null;
      final cleanCity = (city != null && city.isNotEmpty) ? city : null;
      final cleanArea = (area != null && area.isNotEmpty) ? area : null;
      final display = cleanText ??
          [cleanArea, cleanCity].whereType<String>().join(', ');
      return (
        display.isEmpty ? null : display,
        cleanCity,
        cleanArea,
        map.isEmpty ? null : map,
      );
    }
    final str = raw.toString().trim();
    if (str.isEmpty || str == '{}' || str == 'null') return (null, null, null, null);
    return (str, null, null, null);
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final (addrText, addrCity, addrArea, addrMap) = _parseAddress(json['address']);
    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: (json['fullName'] ?? json['name'] ?? json['full_name'])?.toString(),
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'patient',
      gender: json['gender']?.toString(),
      dateOfBirth: (json['dateOfBirth'] ?? json['date_of_birth'] ?? json['dob'])?.toString(),
      weight: json['weight']?.toString(),
      height: json['height']?.toString(),
      address: addrText,
      city: addrCity,
      area: addrArea,
      addressMap: addrMap,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : (json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'phone': phone,
      'role': role,
      'gender': gender,
      'dateOfBirth': dateOfBirth,
      'weight': weight,
      'height': height,
      'address': addressMap ?? address,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phone,
    String? role,
    String? gender,
    String? dateOfBirth,
    String? weight,
    String? height,
    String? address,
    String? city,
    String? area,
    Map<String, dynamic>? addressMap,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      address: address ?? this.address,
      city: city ?? this.city,
      area: area ?? this.area,
      addressMap: addressMap ?? this.addressMap,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
