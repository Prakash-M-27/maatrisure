import 'package:cloud_firestore/cloud_firestore.dart';

class AshaWorker {
  final String id;
  final String publicId;
  final String name;
  final String? email;
  final String? phone;
  final String? village;
  final String role;
  final DateTime createdAt;
  final String? connectedDoctorId;
  final List<String>? assignedPatients;

  AshaWorker({
    required this.id,
    required this.publicId,
    required this.name,
    this.email,
    this.phone,
    this.village,
    this.role = 'asha',
    required this.createdAt,
    this.connectedDoctorId,
    this.assignedPatients,
  });

  factory AshaWorker.fromMap(Map<String, dynamic> map) {
    return AshaWorker(
      id: map['id'] ?? '',
      publicId: map['publicId'] ?? '',
      name: map['name'] ?? '',
      email: map['email'],
      phone: map['phone'],
      village: map['village'],
      role: map['role'] ?? 'asha',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.parse(map['createdAt']))
          : DateTime.now(),
      connectedDoctorId: map['connectedDoctorId'],
      assignedPatients: map['assignedPatients'] != null
          ? List<String>.from(map['assignedPatients'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'publicId': publicId,
      'name': name,
      'email': email,
      'phone': phone,
      'village': village,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'connectedDoctorId': connectedDoctorId,
      'assignedPatients': assignedPatients,
    };
  }

  /// Create a copy with optional new values
  AshaWorker copyWith({
    String? id,
    String? publicId,
    String? name,
    String? email,
    String? phone,
    String? village,
    String? role,
    DateTime? createdAt,
    String? connectedDoctorId,
    List<String>? assignedPatients,
  }) {
    return AshaWorker(
      id: id ?? this.id,
      publicId: publicId ?? this.publicId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      village: village ?? this.village,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      connectedDoctorId: connectedDoctorId ?? this.connectedDoctorId,
      assignedPatients: assignedPatients ?? this.assignedPatients,
    );
  }
}
