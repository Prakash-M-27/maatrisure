enum UserRole { mother, nurse, doctor, admin }

class AppUser {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final UserRole role;
  final String? village;
  final String? ashaId;
  final String? doctorId;
  final int? pregnancyWeek;
  final int? age;
  final String? bloodGroup;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    required this.role,
    this.village,
    this.ashaId,
    this.doctorId,
    this.pregnancyWeek,
    this.age,
    this.bloodGroup,
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'],
      address: map['address'],
      role: UserRole.values.firstWhere(
        (e) => e.toString() == 'UserRole.${map['role']}',
        orElse: () => UserRole.mother,
      ),
      village: map['village'],
      ashaId: map['ashaId'],
      doctorId: map['doctorId'],
      pregnancyWeek: map['pregnancyWeek'],
      age: map['age'],
      bloodGroup: map['bloodGroup'],
      createdAt: DateTime.parse(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'role': role.toString().split('.').last,
      'village': village,
      'ashaId': ashaId,
      'doctorId': doctorId,
      'pregnancyWeek': pregnancyWeek,
      'age': age,
      'bloodGroup': bloodGroup,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}