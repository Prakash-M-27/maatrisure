import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/monitoring_data.dart';
import '../models/doctor.dart';
import '../models/asha_worker.dart';
import '../models/patient.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection names
  static const String _doctorsCollection = 'doctors';
  static const String _ashaWorkersCollection = 'asha_workers';
  static const String _patientsCollection = 'patients';

  // =========================================================================
  // CONNECTION METHODS
  // =========================================================================

  /// Find a doctor by their publicId
  /// Returns the doctor document data or null if not found
  Future<Doctor?> findDoctorByPublicId(String publicId) async {
    QuerySnapshot query = await _firestore
        .collection(_doctorsCollection)
        .where('publicId', isEqualTo: publicId.toLowerCase())
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return Doctor.fromMap(query.docs.first.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Find an ASHA worker by their publicId
  Future<AshaWorker?> findAshaByPublicId(String publicId) async {
    QuerySnapshot query = await _firestore
        .collection(_ashaWorkersCollection)
        .where('publicId', isEqualTo: publicId.toLowerCase())
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return AshaWorker.fromMap(query.docs.first.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Connect a patient to a doctor using doctor's publicId
  /// Returns true if successful, throws exception if doctor not found
  Future<bool> connectPatientToDoctor({
    required String patientId,
    required String doctorPublicId,
  }) async {
    // Find the doctor by publicId
    Doctor? doctor = await findDoctorByPublicId(doctorPublicId);
    
    if (doctor == null) {
      throw Exception('Doctor with ID "$doctorPublicId" not found');
    }

    // Update patient document
    await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .update({
          'connectedDoctorId': doctor.id,
        });

    // Add patient to doctor's connectedPatients array
    await _firestore
        .collection(_doctorsCollection)
        .doc(doctor.id)
        .update({
          'connectedPatients': FieldValue.arrayUnion([patientId]),
        });

    return true;
  }

  /// Connect a patient to an ASHA worker using ASHA's publicId
  Future<bool> connectPatientToAsha({
    required String patientId,
    required String ashaPublicId,
  }) async {
    // Find the ASHA worker by publicId
    AshaWorker? asha = await findAshaByPublicId(ashaPublicId);
    
    if (asha == null) {
      throw Exception('ASHA worker with ID "$ashaPublicId" not found');
    }

    // Update patient document
    await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .update({
          'connectedAshaId': asha.id,
        });

    // Add patient to ASHA's assignedPatients array
    await _firestore
        .collection(_ashaWorkersCollection)
        .doc(asha.id)
        .update({
          'assignedPatients': FieldValue.arrayUnion([patientId]),
        });

    return true;
  }

  /// Connect an ASHA worker to a doctor using doctor's publicId
  Future<bool> connectAshaToDoctor({
    required String ashaId,
    required String doctorPublicId,
  }) async {
    // Find the doctor by publicId
    Doctor? doctor = await findDoctorByPublicId(doctorPublicId);
    
    if (doctor == null) {
      throw Exception('Doctor with ID "$doctorPublicId" not found');
    }

    // Update ASHA worker document
    await _firestore
        .collection(_ashaWorkersCollection)
        .doc(ashaId)
        .update({
          'connectedDoctorId': doctor.id,
        });

    return true;
  }

  /// Get all patients connected to a specific doctor
  Stream<List<Patient>> getConnectedPatients(String doctorId) {
    return _firestore
        .collection(_patientsCollection)
        .where('connectedDoctorId', isEqualTo: doctorId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Patient.fromMap(doc.data()))
            .toList());
  }

  /// Get all patients assigned to a specific ASHA worker
  Stream<List<Patient>> getAssignedPatients(String ashaId) {
    return _firestore
        .collection(_patientsCollection)
        .where('connectedAshaId', isEqualTo: ashaId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Patient.fromMap(doc.data()))
            .toList());
  }

  /// Get mothers for doctor (converts Patient to AppUser for compatibility)
  Stream<List<AppUser>> getMothersForDoctor(String doctorId) {
    return _firestore
        .collection(_patientsCollection)
        .where('connectedDoctorId', isEqualTo: doctorId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              Patient patient = Patient.fromMap(doc.data());
              return _convertPatientToAppUser(patient);
            })
            .toList());
  }

  /// Get mothers for ASHA (converts Patient to AppUser for compatibility)
  Stream<List<AppUser>> getMothersForASHA(String ashaId) {
    return _firestore
        .collection(_patientsCollection)
        .where('connectedAshaId', isEqualTo: ashaId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              Patient patient = Patient.fromMap(doc.data());
              return _convertPatientToAppUser(patient);
            })
            .toList());
  }

  /// Convert Patient to AppUser for legacy compatibility
  AppUser _convertPatientToAppUser(Patient patient) {
    return AppUser(
      id: patient.id,
      name: patient.name,
      phone: patient.phone ?? '',
      email: patient.email ?? '',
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

  /// Get doctor by ID
  Future<Doctor?> getDoctor(String doctorId) async {
    DocumentSnapshot doc = await _firestore
        .collection(_doctorsCollection)
        .doc(doctorId)
        .get();
    
    if (doc.exists) {
      return Doctor.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Get ASHA worker by ID
  Future<AshaWorker?> getAshaWorker(String ashaId) async {
    DocumentSnapshot doc = await _firestore
        .collection(_ashaWorkersCollection)
        .doc(ashaId)
        .get();
    
    if (doc.exists) {
      return AshaWorker.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Get patient by ID
  Future<Patient?> getPatient(String patientId) async {
    DocumentSnapshot doc = await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .get();
    
    if (doc.exists) {
      return Patient.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  // =========================================================================
  // LEGACY METHODS (for backward compatibility)
  // =========================================================================

  // Monitoring Data
  Future<void> addMonitoringData(MonitoringData data) async {
    await _firestore.collection('monitoring_data').doc(data.id).set(data.toMap());
  }

  Future<void> addMonitoringDataAuto(String motherId, Map<String, dynamic> values) async {
    String docId = _firestore.collection('monitoring_data').doc().id;
    print('💾 Saving monitoring data:');
    print('   Collection: monitoring_data');
    print('   Document ID: $docId');
    print('   Mother ID: $motherId');
    print('   Data: $values');
    
    await _firestore.collection('monitoring_data').doc(docId).set({
      'id': docId,
      'motherId': motherId,
      'fetalHeartRate': values['fetalHeartRate'] ?? 0,
      'fetalMovement': values['fetalMovement'] ?? 0,
      'maternalPulse': values['maternalPulse'] ?? 0,
      'systolicBP': values['systolicBP'] ?? 0,
      'diastolicBP': values['diastolicBP'] ?? 0,
      'contractions': values['contractions'] ?? 0,
      'riskLevel': values['riskLevel'] ?? 'low',
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    print('✅ Data saved successfully!');
  }

  Stream<List<MonitoringData>> getMonitoringDataStream(String motherId) {
    print('🔍 Querying monitoring_data for motherId: $motherId');
    return _firestore
        .collection('monitoring_data')
        .where('motherId', isEqualTo: motherId)
        .snapshots()
        .map((snapshot) {
          print('   Found ${snapshot.docs.length} documents');
          var docs = snapshot.docs.map((doc) {
            print('   Doc data: ${doc.data()}');
            return MonitoringData.fromMap(doc.data());
          }).toList();
          
          // Sort in memory instead of Firestore
          docs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return docs;
        });
  }

  // Get mothers assigned to ASHA (legacy method - DEPRECATED, use getMothersForASHA instead)
  Stream<List<AppUser>> getMothersForASHALegacy(String ashaId) {
    print('⚠️ WARNING: Using legacy users collection');
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'mother')
        .where('ashaId', isEqualTo: ashaId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppUser.fromMap(doc.data()))
            .toList());
  }

  // Get mothers assigned to doctor (legacy method - DEPRECATED, use getMothersForDoctor instead)
  Stream<List<AppUser>> getMothersForDoctorLegacy(String doctorId) {
    print('⚠️ WARNING: Using legacy users collection');
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'mother')
        .where('doctorId', isEqualTo: doctorId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppUser.fromMap(doc.data()))
            .toList());
  }

  // Get high-risk patients for doctors
  Stream<List<AppUser>> getHighRiskPatients() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'mother')
        .snapshots()
        .asyncMap((snapshot) async {
      List<AppUser> highRiskMothers = [];
      
      for (var doc in snapshot.docs) {
        AppUser mother = AppUser.fromMap(doc.data());
        
        // Check latest monitoring data for risk level
        QuerySnapshot monitoringSnapshot = await _firestore
            .collection('monitoring_data')
            .where('motherId', isEqualTo: mother.id)
            .limit(1)
            .get();
            
        if (monitoringSnapshot.docs.isNotEmpty) {
          MonitoringData latestData = MonitoringData.fromMap(
            monitoringSnapshot.docs.first.data() as Map<String, dynamic>
          );
          
          if (latestData.riskLevel == RiskLevel.high) {
            highRiskMothers.add(mother);
          }
        }
      }
      
      return highRiskMothers;
    });
  }

  // Emergency alert
  Future<void> createEmergencyAlert(String motherId, String message) async {
    await _firestore.collection('emergency_alerts').add({
      'motherId': motherId,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
      'resolved': false,
    });
  }

  // Get referrals for ASHA workers (nurses)
  Stream<List<Map<String, dynamic>>> getReferralsForASHA(String ashaId) {
    return _firestore
        .collection('referrals')
        .where('ashaId', isEqualTo: ashaId)
        .where('status', isEqualTo: 'pending')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data())
            .toList());
  }

  // Get doctor advice for mother
  Stream<List<Map<String, dynamic>>> getDoctorAdviceForMother(String motherId) {
    return _firestore
        .collection('emergency_alerts')
        .where('motherId', isEqualTo: motherId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data())
            .where((data) => data['message'].toString().startsWith('Doctor advice:'))
            .toList());
  }

  // Get appointment for mother
  Stream<Map<String, dynamic>?> getAppointmentForMother(String motherId) async* {
    print('📅 Querying appointments for motherId: $motherId');
    
    // First try to get the document directly
    try {
      DocumentSnapshot doc = await _firestore.collection('appointments').doc(motherId).get();
      print('   Document exists: ${doc.exists}');
      if (doc.exists) {
        print('   Data: ${doc.data()}');
        yield doc.data() as Map<String, dynamic>?;
      } else {
        print('   ⚠️ Document not found in Firebase');
        // Try querying by motherId field
        QuerySnapshot query = await _firestore
            .collection('appointments')
            .where('motherId', isEqualTo: motherId)
            .limit(1)
            .get();
        print('   Query found ${query.docs.length} documents');
        if (query.docs.isNotEmpty) {
          print('   Using first query result');
          yield query.docs.first.data() as Map<String, dynamic>?;
        } else {
          yield null;
        }
      }
    } catch (e) {
      print('   ❌ Error: $e');
      yield null;
    }
    
    // Then listen to real-time updates
    await for (var snapshot in _firestore.collection('appointments').doc(motherId).snapshots()) {
      if (snapshot.exists) {
        yield snapshot.data();
      }
    }
  }

  // Get alerts for mother
  Stream<List<Map<String, dynamic>>> getAlertsForMother(String motherId) {
    return _firestore
        .collection('alerts')
        .where('motherId', isEqualTo: motherId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}
