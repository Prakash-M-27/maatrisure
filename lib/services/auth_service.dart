import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user.dart';
import '../models/doctor.dart';
import '../models/asha_worker.dart';
import '../models/patient.dart';

/// Custom exceptions for auth operations
class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  
  @override
  String toString() => message;
}

class PublicIdException extends AuthException {
  PublicIdException(super.message);
}

class UniquenessException extends AuthException {
  UniquenessException(super.message);
}

/// Enum for user roles with publicId prefix requirements
enum UserRoleNew {
  doctor('doctor', 'doc'),
  asha('asha', 'asha'),
  patient('patient', 'patient');

  final String roleName;
  final String publicIdPrefix;
  
  const UserRoleNew(this.roleName, this.publicIdPrefix);
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Collection names
  static const String _doctorsCollection = 'doctors';
  static const String _ashaWorkersCollection = 'asha_workers';
  static const String _patientsCollection = 'patients';
  static const String _usersCollection = 'users'; // Legacy - for migration

  // =========================================================================
  // AUTHENTICATION METHODS
  // =========================================================================

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    final GoogleSignInAuthentication? googleAuth = await googleUser?.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth?.accessToken,
      idToken: googleAuth?.idToken,
    );

    return await _auth.signInWithCredential(credential);
  }

  Future<void> sendOTP(String phoneNumber) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) {},
      verificationFailed: (FirebaseAuthException e) {
        throw e;
      },
      codeSent: (String verificationId, int? resendToken) {},
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  Future<UserCredential> verifyOTP(String verificationId, String smsCode) async {
    PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return await _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // =========================================================================
  // PUBLIC ID VALIDATION METHODS
  // =========================================================================

  /// Validates that the publicId has the correct prefix for the given role
  /// 
  /// Throws [PublicIdException] if validation fails
  static void validatePublicIdPrefix(String publicId, UserRoleNew role) {
    if (publicId.isEmpty) {
      throw PublicIdException('Public ID cannot be empty');
    }
    
    if (!publicId.toLowerCase().startsWith(role.publicIdPrefix.toLowerCase())) {
      throw PublicIdException(
        'Public ID must start with "${role.publicIdPrefix}" for ${role.roleName}s. '
        'Example: ${role.publicIdPrefix}123'
      );
    }
  }

  /// Validates publicId format (alphanumeric only, minimum length)
  static bool isValidPublicIdFormat(String publicId) {
    // Minimum 3 characters after prefix, maximum 30
    if (publicId.length < 3 || publicId.length > 30) {
      return false;
    }
    // Only alphanumeric allowed
    final regex = RegExp(r'^[a-zA-Z0-9]+$');
    return regex.hasMatch(publicId);
  }

  /// Checks if a publicId is unique in the respective collection
  /// 
  /// Returns true if unique (not taken), false if already exists
  Future<bool> checkPublicIdUniqueness(String publicId, UserRoleNew role) async {
    String collectionName = _getCollectionNameForRole(role);
    
    QuerySnapshot query = await _firestore
        .collection(collectionName)
        .where('publicId', isEqualTo: publicId.toLowerCase())
        .limit(1)
        .get();
    
    return query.docs.isEmpty;
  }

  /// Combined validation: prefix + uniqueness check
  /// 
  /// Throws [PublicIdException] for prefix issues
  /// Throws [UniquenessException] if publicId already exists
  Future<void> validateAndCheckPublicId(String publicId, UserRoleNew role) async {
    // First validate prefix
    validatePublicIdPrefix(publicId, role);
    
    // Check format
    if (!isValidPublicIdFormat(publicId)) {
      throw PublicIdException(
        'Public ID must be 3-30 alphanumeric characters'
      );
    }
    
    // Then check uniqueness
    bool isUnique = await checkPublicIdUniqueness(publicId, role);
    if (!isUnique) {
      throw UniquenessException(
        'This Public ID is already taken. Please choose a different one.'
      );
    }
  }

  // =========================================================================
  // USER CREATION METHODS (Role-based collections)
  // =========================================================================

  /// Creates a new user in the appropriate role-based collection
  /// 
  /// [publicId] - The unique public ID for the user
  /// [role] - The role (doctor, asha, patient)
  /// [userData] - Map containing: name, email, phone, and role-specific fields
  Future<void> createUserWithPublicId({
    required String uid,
    required String publicId,
    required UserRoleNew role,
    required Map<String, dynamic> userData,
  }) async {
    String collectionName = _getCollectionNameForRole(role);
    
    // Prepare the document data
    Map<String, dynamic> documentData = {
      'id': uid,
      'publicId': publicId.toLowerCase(),
      'name': userData['name'] ?? '',
      'email': userData['email'],
      'phone': userData['phone'],
      'role': role.roleName,
      'createdAt': FieldValue.serverTimestamp(),
    };
    
    // Add role-specific fields
    switch (role) {
      case UserRoleNew.doctor:
        documentData['address'] = userData['address'];
        documentData['connectedPatients'] = <String>[];
        break;
      case UserRoleNew.asha:
        documentData['village'] = userData['village'];
        documentData['connectedDoctorId'] = null;
        documentData['assignedPatients'] = <String>[];
        break;
      case UserRoleNew.patient:
        documentData['address'] = userData['address'];
        documentData['village'] = userData['village'];
        documentData['age'] = userData['age'];
        documentData['pregnancyWeek'] = userData['pregnancyWeek'];
        documentData['bloodGroup'] = userData['bloodGroup'];
        documentData['connectedDoctorId'] = null;
        documentData['connectedAshaId'] = null;
        break;
    }
    
    await _firestore.collection(collectionName).doc(uid).set(documentData);
  }

  /// Legacy method - writes to users collection (deprecated)
  /// Kept for backward compatibility during migration
  Future<void> createUser(AppUser user) async {
    await _firestore.collection(_usersCollection).doc(user.id).set(user.toMap());
  }

  // =========================================================================
  // USER RETRIEVAL METHODS
  // =========================================================================

  /// Gets the role from Firestore by checking all collections
  /// Returns the role string ('doctor', 'asha', 'patient') or null if not found
  Future<String?> getUserRole(String uid) async {
    // Check doctors collection
    DocumentSnapshot doctorDoc = await _firestore
        .collection(_doctorsCollection)
        .doc(uid)
        .get();
    if (doctorDoc.exists) return 'doctor';
    
    // Check asha_workers collection
    DocumentSnapshot ashaDoc = await _firestore
        .collection(_ashaWorkersCollection)
        .doc(uid)
        .get();
    if (ashaDoc.exists) return 'asha';
    
    // Check patients collection
    DocumentSnapshot patientDoc = await _firestore
        .collection(_patientsCollection)
        .doc(uid)
        .get();
    if (patientDoc.exists) return 'patient';
    
    // Fallback: check legacy users collection
    DocumentSnapshot legacyDoc = await _firestore
        .collection(_usersCollection)
        .doc(uid)
        .get();
    if (legacyDoc.exists) {
      final data = legacyDoc.data();
      if (data != null && data is Map<String, dynamic>) {
        return data['role'] as String?;
      }
    }
    
    return null;
  }

  /// Gets a doctor by Firebase UID
  Future<Doctor?> getDoctor(String uid) async {
    DocumentSnapshot doc = await _firestore
        .collection(_doctorsCollection)
        .doc(uid)
        .get();
    
    if (doc.exists) {
      return Doctor.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Gets an ASHA worker by Firebase UID
  Future<AshaWorker?> getAshaWorker(String uid) async {
    DocumentSnapshot doc = await _firestore
        .collection(_ashaWorkersCollection)
        .doc(uid)
        .get();
    
    if (doc.exists) {
      return AshaWorker.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Gets a patient by Firebase UID
  Future<Patient?> getPatient(String uid) async {
    DocumentSnapshot doc = await _firestore
        .collection(_patientsCollection)
        .doc(uid)
        .get();
    
    if (doc.exists) {
      return Patient.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Gets user data based on their role
  /// Returns the appropriate model or null
  Future<AppUser?> getUser(String uid) async {
    String? role = await getUserRole(uid);
    
    switch (role) {
      case 'doctor':
        Doctor? doctor = await getDoctor(uid);
        if (doctor != null) {
          return _convertDoctorToAppUser(doctor);
        }
        break;
      case 'asha':
        AshaWorker? asha = await getAshaWorker(uid);
        if (asha != null) {
          return _convertAshaToAppUser(asha);
        }
        break;
      case 'patient':
        Patient? patient = await getPatient(uid);
        if (patient != null) {
          return _convertPatientToAppUser(patient);
        }
        break;
      default:
        // Fallback to legacy users collection
        DocumentSnapshot doc = await _firestore
            .collection(_usersCollection)
            .doc(uid)
            .get();
        if (doc.exists) {
          return AppUser.fromMap(doc.data() as Map<String, dynamic>);
        }
    }
    return null;
  }

  /// Converts Doctor to legacy AppUser format
  AppUser _convertDoctorToAppUser(Doctor doctor) {
    return AppUser(
      id: doctor.id,
      name: doctor.name,
      phone: doctor.phone ?? '',
      email: doctor.email,
      address: doctor.address,
      role: UserRole.doctor,
      doctorId: doctor.id,
      createdAt: doctor.createdAt,
    );
  }

  /// Converts AshaWorker to legacy AppUser format
  AppUser _convertAshaToAppUser(AshaWorker asha) {
    return AppUser(
      id: asha.id,
      name: asha.name,
      phone: asha.phone ?? '',
      email: asha.email,
      address: null,
      role: UserRole.nurse,
      village: asha.village,
      ashaId: asha.id,
      createdAt: asha.createdAt,
    );
  }

  /// Converts Patient to legacy AppUser format
  AppUser _convertPatientToAppUser(Patient patient) {
    return AppUser(
      id: patient.id,
      name: patient.name,
      phone: patient.phone ?? '',
      email: patient.email,
      address: patient.address,
      role: UserRole.mother,
      village: patient.village,
      ashaId: patient.connectedAshaId,
      doctorId: patient.connectedDoctorId,
      age: patient.age,
      pregnancyWeek: patient.pregnancyWeek,
      bloodGroup: patient.bloodGroup,
      createdAt: patient.createdAt,
    );
  }

  // =========================================================================
  // HELPER METHODS
  // =========================================================================

  /// Returns the collection name for a given role
  static String _getCollectionNameForRole(UserRoleNew role) {
    switch (role) {
      case UserRoleNew.doctor:
        return _doctorsCollection;
      case UserRoleNew.asha:
        return _ashaWorkersCollection;
      case UserRoleNew.patient:
        return _patientsCollection;
    }
  }

  /// Converts legacy UserRole to new UserRoleNew
  static UserRoleNew? convertLegacyRole(UserRole? legacyRole) {
    if (legacyRole == null) return null;
    
    switch (legacyRole) {
      case UserRole.doctor:
        return UserRoleNew.doctor;
      case UserRole.nurse:
        return UserRoleNew.asha;
      case UserRole.mother:
        return UserRoleNew.patient;
      default:
        return null;
    }
  }

  /// Gets role-specific display name
  static String getRoleDisplayName(UserRoleNew role) {
    switch (role) {
      case UserRoleNew.doctor:
        return 'Doctor';
      case UserRoleNew.asha:
        return 'ASHA Worker';
      case UserRoleNew.patient:
        return 'Patient';
    }
  }

  /// Gets the publicId hint for a role
  static String getPublicIdHint(UserRoleNew role) {
    switch (role) {
      case UserRoleNew.doctor:
        return 'e.g., doc123';
      case UserRoleNew.asha:
        return 'e.g., asha123';
      case UserRoleNew.patient:
        return 'e.g., patient123';
    }
  }
}
