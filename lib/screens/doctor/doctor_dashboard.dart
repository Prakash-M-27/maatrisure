import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../utils/app_colors.dart';
import '../../models/user.dart';
import '../../models/monitoring_data.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/public_id_service.dart';
import '../login_selection_screen.dart';
import 'patient_detail_screen.dart';

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final PublicIdService _publicIdService = PublicIdService();
  AppUser? _currentUser;
  String? _myPublicId;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    User? user = _authService.currentUser;
    if (user != null) {
      AppUser? appUser = await _authService.getUser(user.uid);
      String? publicId = await _publicIdService.getPublicIdByUid(user.uid);
      setState(() {
        _currentUser = appUser;
        _myPublicId = publicId;
      });
    }
  }

  Future<void> _signOut() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginSelectionScreen()),
      );
    }
  }

  void _showDoctorId() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Doctor ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share this ID with patients so they can connect with you:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _myPublicId ?? 'Loading...',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      if (_myPublicId != null) {
                        await Clipboard.setData(ClipboardData(text: _myPublicId!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ID copied to clipboard')),
                        );
                      }
                    },
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _generateAIRiskSummary(MonitoringData? data) {
    if (data == null) return 'No recent data available';
    
    List<String> concerns = [];
    
    if (data.fetalHeartRate < 110 || data.fetalHeartRate > 160) {
      concerns.add('Abnormal fetal heart rate (${data.fetalHeartRate.toInt()} BPM)');
    }
    
    if (data.systolicBP > 140 || data.diastolicBP > 90) {
      concerns.add('Hypertension (${data.systolicBP.toInt()}/${data.diastolicBP.toInt()} mmHg)');
    }
    
    if (data.contractions > 5) {
      concerns.add('Frequent contractions (${data.contractions}/10min)');
    }
    
    if (concerns.isEmpty) {
      return 'All parameters within normal range. Continue routine monitoring.';
    }
    
    return 'Concerns: ${concerns.join(', ')}. Recommend immediate evaluation.';
  }

  Stream<List<AppUser>> _getHighRiskPatientsFromList(List<AppUser> patients) async* {
    List<AppUser> highRiskPatients = [];

    for (AppUser patient in patients) {
      QuerySnapshot monitoringSnapshot = await FirebaseFirestore.instance
          .collection('monitoring_data')
          .where('motherId', isEqualTo: patient.id)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (monitoringSnapshot.docs.isNotEmpty) {
        MonitoringData latestData = MonitoringData.fromMap(
          monitoringSnapshot.docs.first.data() as Map<String, dynamic>
        );

        // Calculate risk level based on vital signs
        RiskLevel calculatedRisk = _calculateRiskLevel(latestData);
        if (calculatedRisk == RiskLevel.high) {
          highRiskPatients.add(patient);
        }
      }
    }

    yield highRiskPatients;
  }

  RiskLevel _calculateRiskLevel(MonitoringData data) {
    int riskScore = 0;

    // Fetal Heart Rate assessment
    if (data.fetalHeartRate < 110 || data.fetalHeartRate > 160) {
      riskScore += 2; // Critical
    } else if (data.fetalHeartRate < 120 || data.fetalHeartRate > 150) {
      riskScore += 1; // Moderate
    }

    // Blood Pressure assessment
    if (data.systolicBP > 140 || data.diastolicBP > 90) {
      riskScore += 2; // Critical
    } else if (data.systolicBP > 130 || data.diastolicBP > 85) {
      riskScore += 1; // Moderate
    }

    // Contractions assessment
    if (data.contractions > 5) {
      riskScore += 2; // Critical
    } else if (data.contractions > 3) {
      riskScore += 1; // Moderate
    }

    // Determine risk level based on score
    if (riskScore >= 4) {
      return RiskLevel.high;
    } else if (riskScore >= 2) {
      return RiskLevel.medium;
    } else {
      return RiskLevel.low;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Dr. ${_currentUser?.name ?? 'Doctor'}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showDoctorId,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Summary Cards
            Container(
              padding: const EdgeInsets.all(16),
              child: StreamBuilder<List<AppUser>>(
                stream: _currentUser != null 
                    ? _firestoreService.getMothersForDoctor(_currentUser!.id)
                    : const Stream.empty(),
                builder: (context, snapshot) {
                  int totalPatients = snapshot.data?.length ?? 0;
                  return Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Total Patients',
                          '$totalPatients',
                          Icons.people,
                          AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StreamBuilder<List<AppUser>>(
                          stream: _getHighRiskPatientsFromList(snapshot.data ?? []),
                          builder: (context, highRiskSnapshot) {
                            int highRiskCount = highRiskSnapshot.data?.length ?? 0;
                            int normalCount = totalPatients - highRiskCount;
                            return _buildSummaryCard(
                              'High Risk',
                              '$highRiskCount',
                              Icons.warning,
                              AppColors.error,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StreamBuilder<List<AppUser>>(
                          stream: _getHighRiskPatientsFromList(snapshot.data ?? []),
                          builder: (context, highRiskSnapshot) {
                            int highRiskCount = highRiskSnapshot.data?.length ?? 0;
                            int normalCount = totalPatients - highRiskCount;
                            return _buildSummaryCard(
                              'Normal',
                              '$normalCount',
                              Icons.check_circle,
                              AppColors.success,
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // High Risk Patients
            StreamBuilder<List<AppUser>>(
              stream: _currentUser != null 
                  ? _firestoreService.getMothersForDoctor(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No patients assigned yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Mothers will appear here when they add your Doctor ID',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                // Filter high-risk patients
                return StreamBuilder<List<AppUser>>(
                  stream: _getHighRiskPatientsFromList(snapshot.data!),
                  builder: (context, highRiskSnapshot) {
                    List<AppUser> highRiskPatients = highRiskSnapshot.data ?? [];
                    List<AppUser> allPatients = snapshot.data!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(
                            'My Patients (${allPatients.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (highRiskPatients.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Text(
                              'High-Risk Patients',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: allPatients.length,
                          itemBuilder: (context, index) {
                            AppUser patient = allPatients[index];
                            bool isHighRisk = highRiskPatients.contains(patient);
                            return _buildPatientCard(patient, isHighRisk);
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildAshaWorkersSection(allPatients),
                      ],
                    );
                  },
                );
              },
            ),

            // Emergency Contacts
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Emergency Contacts',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.error,
                        child: Icon(Icons.emergency, color: Colors.white, size: 20),
                      ),
                      title: const Text('Ambulance'),
                      subtitle: const Text('108'),
                      trailing: IconButton(
                        icon: const Icon(Icons.call, color: AppColors.primary),
                        onPressed: () => _makeCall('108'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Widget _buildSummaryCard(String title, String count, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              count,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(AppUser patient, bool isHighRisk) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isHighRisk ? 4 : 2,
      color: isHighRisk ? AppColors.error.withOpacity(0.05) : null,
      child: StreamBuilder<List<MonitoringData>>(
        stream: _firestoreService.getMonitoringDataStream(patient.id),
        builder: (context, monitoringSnapshot) {
          MonitoringData? latestData;
          if (monitoringSnapshot.hasData && monitoringSnapshot.data!.isNotEmpty) {
            latestData = monitoringSnapshot.data!.first;
          }

          return FutureBuilder<AppUser?>(
            future: patient.ashaId != null ? _authService.getUser(patient.ashaId!) : null,
            builder: (context, ashaSnapshot) {
              AppUser? ashaWorker = ashaSnapshot.data;

              return ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: isHighRisk ? AppColors.error : AppColors.primary,
                  child: Text(
                    patient.name.isNotEmpty ? patient.name.substring(0, 1).toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  patient.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (patient.pregnancyWeek != null)
                      Text('Week ${patient.pregnancyWeek} • Age ${patient.age ?? 'N/A'}'),
                    if (patient.village != null)
                      Text('Village: ${patient.village}'),
                    if (ashaWorker != null)
                      Text('ASHA: ${ashaWorker.name}', style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isHighRisk ? AppColors.error : AppColors.success,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isHighRisk ? 'HIGH RISK' : 'NORMAL',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ASHA Info
                        if (ashaWorker != null)
                          FutureBuilder<String?>(
                            future: _publicIdService.getPublicIdByUid(ashaWorker.id),
                            builder: (context, publicIdSnapshot) {
                              String? ashaPublicId = publicIdSnapshot.data;
                              return Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.secondary),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.person, color: AppColors.secondary, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Connected ASHA Worker', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                          Text(ashaWorker.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                          if (ashaPublicId != null)
                                            Text('ID: $ashaPublicId', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        // AI Risk Summary
                        Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isHighRisk 
                            ? AppColors.error.withOpacity(0.1)
                            : AppColors.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isHighRisk ? AppColors.error : AppColors.success,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.psychology,
                                size: 16,
                                color: isHighRisk ? AppColors.error : AppColors.success,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'AI Risk Assessment',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isHighRisk ? AppColors.error : AppColors.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _generateAIRiskSummary(latestData),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => PatientDetailScreen(patient: patient),
                                ),
                              );
                            },
                            icon: const Icon(Icons.visibility),
                            label: const Text('View Details'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              _showReferralDialog(patient);
                            },
                            icon: const Icon(Icons.local_hospital),
                            label: const Text('Refer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

  Widget _buildAshaWorkersSection(List<AppUser> allPatients) {
    Map<String, List<AppUser>> ashaPatientMap = {};
    
    for (var patient in allPatients) {
      if (patient.ashaId != null) {
        ashaPatientMap.putIfAbsent(patient.ashaId!, () => []).add(patient);
      }
    }

    if (ashaPatientMap.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ASHA Workers',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...ashaPatientMap.entries.map((entry) {
            String ashaId = entry.key;
            int patientCount = entry.value.length;
            
            return FutureBuilder<String?>(
              future: _publicIdService.getPublicIdByUid(ashaId),
              builder: (ashaPublicIdContext, ashaPublicIdSnapshot) {
                String? ashaPublicId = ashaPublicIdSnapshot.data;
                return FutureBuilder<AppUser?>(
                  future: _authService.getUser(ashaId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    AppUser asha = snapshot.data!;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.secondary,
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(asha.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (ashaPublicId != null)
                              Text('ID: $ashaPublicId'),
                            Text('Phone: ${asha.phone}'),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$patientCount patient${patientCount > 1 ? 's' : ''}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          }).toList(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showReferralDialog(AppUser patient) {
    String selectedReferralType = 'Emergency Hospital';
    final TextEditingController notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Refer ${patient.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select referral type:'),
              const SizedBox(height: 16),
              RadioListTile<String>(
                title: const Text('Emergency Hospital'),
                subtitle: const Text('Immediate admission required'),
                value: 'Emergency Hospital',
                groupValue: selectedReferralType,
                onChanged: (value) {
                  setState(() => selectedReferralType = value!);
                },
              ),
              RadioListTile<String>(
                title: const Text('Specialist Consultation'),
                subtitle: const Text('Schedule with specialist'),
                value: 'Specialist Consultation',
                groupValue: selectedReferralType,
                onChanged: (value) {
                  setState(() => selectedReferralType = value!);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional Notes',
                  border: OutlineInputBorder(),
                  hintText: 'Enter referral reason and notes...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _createReferral(patient, selectedReferralType, notesController.text);
                Navigator.of(context).pop();
              },
              child: const Text('Confirm Referral'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createReferral(AppUser patient, String referralType, String notes) async {
    try {
      // Create referral document in Firestore
      await FirebaseFirestore.instance.collection('referrals').add({
        'patientId': patient.id,
        'patientName': patient.name,
        'doctorId': _currentUser?.id,
        'doctorName': _currentUser?.name,
        'ashaId': patient.ashaId, // Include ASHA ID so nurses can see referrals
        'referralType': referralType,
        'notes': notes,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      // Also create an emergency alert for immediate attention
      await FirebaseFirestore.instance.collection('emergency_alerts').add({
        'motherId': patient.id,
        'message': 'URGENT REFERRAL: $referralType - $notes',
        'timestamp': FieldValue.serverTimestamp(),
        'resolved': false,
        'type': 'referral',
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${patient.name} referred successfully for $referralType'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create referral: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}