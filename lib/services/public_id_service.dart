import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

/// Service for managing publicId operations
class PublicIdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get publicId for current user
  Future<String?> getCurrentUserPublicId() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return await getPublicIdByUid(uid);
  }

  /// Get publicId by Firebase UID
  Future<String?> getPublicIdByUid(String uid) async {
    // Check doctors
    final doctorDoc = await _firestore.collection('doctors').doc(uid).get();
    if (doctorDoc.exists) {
      return doctorDoc.data()?['publicId'];
    }

    // Check asha_workers
    final ashaDoc = await _firestore.collection('asha_workers').doc(uid).get();
    if (ashaDoc.exists) {
      return ashaDoc.data()?['publicId'];
    }

    // Check patients
    final patientDoc = await _firestore.collection('patients').doc(uid).get();
    if (patientDoc.exists) {
      return patientDoc.data()?['publicId'];
    }

    return null;
  }

  /// Get UID by publicId (searches all collections)
  Future<String?> getUidByPublicId(String publicId) async {
    final normalizedId = publicId.toLowerCase();

    // Check doctors
    final doctorQuery = await _firestore
        .collection('doctors')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (doctorQuery.docs.isNotEmpty) {
      return doctorQuery.docs.first.id;
    }

    // Check asha_workers
    final ashaQuery = await _firestore
        .collection('asha_workers')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (ashaQuery.docs.isNotEmpty) {
      return ashaQuery.docs.first.id;
    }

    // Check patients
    final patientQuery = await _firestore
        .collection('patients')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (patientQuery.docs.isNotEmpty) {
      return patientQuery.docs.first.id;
    }

    return null;
  }
}
