import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/public_id_service.dart';
import '../../models/patient.dart';

class DebugConnectionScreen extends StatefulWidget {
  const DebugConnectionScreen({super.key});

  @override
  State<DebugConnectionScreen> createState() => _DebugConnectionScreenState();
}

class _DebugConnectionScreenState extends State<DebugConnectionScreen> {
  final AuthService _authService = AuthService();
  final PublicIdService _publicIdService = PublicIdService();
  Patient? _currentPatient;
  String? _myPublicId;
  String? _connectedDoctorPublicId;
  String? _connectedAshaPublicId;
  int _monitoringDataCount = 0;

  @override
  void initState() {
    super.initState();
    _loadDebugInfo();
  }

  Future<void> _loadDebugInfo() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      print('🔍 DEBUG: Loading info for user ${user.uid}');
      
      // Get patient from new collection
      Patient? patient = await _authService.getPatient(user.uid);
      String? publicId = await _publicIdService.getPublicIdByUid(user.uid);
      
      setState(() {
        _currentPatient = patient;
        _myPublicId = publicId;
      });
      
      print('   Patient publicId: $publicId');
      print('   Connected Doctor UID: ${patient?.connectedDoctorId}');
      print('   Connected ASHA UID: ${patient?.connectedAshaId}');

      // Get connected doctor's publicId
      if (patient?.connectedDoctorId != null) {
        String? doctorPublicId = await _publicIdService.getPublicIdByUid(patient!.connectedDoctorId!);
        setState(() => _connectedDoctorPublicId = doctorPublicId);
        print('   Connected Doctor publicId: $doctorPublicId');
      }
      
      // Get connected ASHA's publicId
      if (patient?.connectedAshaId != null) {
        String? ashaPublicId = await _publicIdService.getPublicIdByUid(patient!.connectedAshaId!);
        setState(() => _connectedAshaPublicId = ashaPublicId);
        print('   Connected ASHA publicId: $ashaPublicId');
      }

      QuerySnapshot monitoringSnapshot = await FirebaseFirestore.instance
          .collection('monitoring_data')
          .where('motherId', isEqualTo: user.uid)
          .get();
      setState(() => _monitoringDataCount = monitoringSnapshot.docs.length);
      print('   Monitoring data count: $_monitoringDataCount');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Connection'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Patient Info',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Public ID: ${_myPublicId ?? "Loading..."}', 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Name: ${_currentPatient?.name ?? "Loading..."}'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _connectedDoctorPublicId != null ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Doctor Connection:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _connectedDoctorPublicId != null ? AppColors.success : AppColors.error,
                            ),
                          ),
                          Text(
                            _connectedDoctorPublicId ?? "❌ NOT CONNECTED",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _connectedDoctorPublicId != null ? AppColors.textPrimary : AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _connectedAshaPublicId != null ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ASHA Connection:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _connectedAshaPublicId != null ? AppColors.success : AppColors.error,
                            ),
                          ),
                          Text(
                            _connectedAshaPublicId ?? "❌ NOT CONNECTED",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _connectedAshaPublicId != null ? AppColors.textPrimary : AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Monitoring Data',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Total Records: $_monitoringDataCount'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loadDebugInfo,
                child: const Text('Refresh'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
