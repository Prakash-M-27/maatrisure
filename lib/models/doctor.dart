import 'package:cloud_firestore/cloud_firestore.dart';

class Doctor {
  final String id;
  final String publicId;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final String role;
  final DateTime createdAt;
  final List<String>? connectedPatients;

  Doctor({
    required this.id,
    required this.publicId,
    required this.name,
    this.email,
    this.phone,
    this.address,
    this.role = 'doctor',
    required this.createdAt,
    this.connectedPatients,
  });

  factory Doctor.fromMap(Map<String, dynamic> map) {
    return Doctor(
      id: map['id'] ?? '',
      publicId: map['publicId'] ?? '',
      name: map['name'] ?? '',
      email: map['email'],
      phone: map['phone'],
      address: map['address'],
      role: map['role'] ?? 'doctor',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.parse(map['createdAt']))
          : DateTime.now(),
      connectedPatients: map['connectedPatients'] != null
          ? List<String>.from(map['connectedPatients'])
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
      'address': address,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'connectedPatients': connectedPatients,
    };
  }

  /// Create a copy with optional new values
  Doctor copyWith({
    String? id,
    String? publicId,
    String? name,
    String? email,
    String? phone,
    String? address,
    String? role,
    DateTime? createdAt,
    List<String>? connectedPatients,
  }) {
    return Doctor(
      id: id ?? this.id,
      publicId: publicId ?? this.publicId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      connectedPatients: connectedPatients ?? this.connectedPatients,
    );
  }
}
