import 'package:cloud_firestore/cloud_firestore.dart';

class Patient {
  final String id;
  final String publicId;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final String? village;
  final String role;
  final DateTime createdAt;
  final String? connectedDoctorId;
  final String? connectedAshaId;
  final int? age;
  final int? pregnancyWeek;
  final String? bloodGroup;

  Patient({
    required this.id,
    required this.publicId,
    required this.name,
    this.email,
    this.phone,
    this.address,
    this.village,
    this.role = 'patient',
    required this.createdAt,
    this.connectedDoctorId,
    this.connectedAshaId,
    this.age,
    this.pregnancyWeek,
    this.bloodGroup,
  });

  factory Patient.fromMap(Map<String, dynamic> map) {
    return Patient(
      id: map['id'] ?? '',
      publicId: map['publicId'] ?? '',
      name: map['name'] ?? '',
      email: map['email'],
      phone: map['phone'],
      address: map['address'],
      village: map['village'],
      role: map['role'] ?? 'patient',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.parse(map['createdAt']))
          : DateTime.now(),
      connectedDoctorId: map['connectedDoctorId'],
      connectedAshaId: map['connectedAshaId'],
      age: map['age'],
      pregnancyWeek: map['pregnancyWeek'],
      bloodGroup: map['bloodGroup'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'publicId': publicId,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'village': village,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'connectedDoctorId': connectedDoctorId,
      'connectedAshaId': connectedAshaId,
      'age': age,
      'pregnancyWeek': pregnancyWeek,
      'bloodGroup': bloodGroup,
    };
  }

  /// Create a copy with optional new values
  Patient copyWith({
    String? id,
    String? publicId,
    String? name,
    String? email,
    String? phone,
    String? address,
    String? village,
    String? role,
    DateTime? createdAt,
    String? connectedDoctorId,
    String? connectedAshaId,
    int? age,
    int? pregnancyWeek,
    String? bloodGroup,
  }) {
    return Patient(
      id: id ?? this.id,
      publicId: publicId ?? this.publicId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      village: village ?? this.village,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      connectedDoctorId: connectedDoctorId ?? this.connectedDoctorId,
      connectedAshaId: connectedAshaId ?? this.connectedAshaId,
      age: age ?? this.age,
      pregnancyWeek: pregnancyWeek ?? this.pregnancyWeek,
      bloodGroup: bloodGroup ?? this.bloodGroup,
    );
  }

  /// Check if patient has a connected doctor
  bool get hasConnectedDoctor => connectedDoctorId != null && connectedDoctorId!.isNotEmpty;

  /// Check if patient has a connected ASHA worker
  bool get hasConnectedAsha => connectedAshaId != null && connectedAshaId!.isNotEmpty;
}
