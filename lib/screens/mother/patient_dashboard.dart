import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_colors.dart';
import '../../models/user.dart';
import '../../models/monitoring_data.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/public_id_service.dart';
import '../../models/patient.dart';
import '../../models/doctor.dart';
import '../../models/asha_worker.dart';
import '../login_selection_screen.dart';
import 'monitoring_screen.dart';
import 'emergency_screen.dart';
import 'webview_screen.dart';
import 'debug_connection_screen.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final PublicIdService _publicIdService = PublicIdService();
  AppUser? _currentUser;
  Patient? _currentPatient;
  MonitoringData? _latestData;
  String? _myPublicId;
  String? _connectedDoctorPublicId;
  String? _connectedAshaPublicId;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    User? user = _authService.currentUser;
    if (user != null) {
      AppUser? appUser = await _authService.getUser(user.uid);
      Patient? patient = await _authService.getPatient(user.uid);
      String? publicId = await _publicIdService.getPublicIdByUid(user.uid);
      
      // Get connected doctor's publicId
      String? doctorPublicId;
      if (patient?.connectedDoctorId != null) {
        doctorPublicId = await _publicIdService.getPublicIdByUid(patient!.connectedDoctorId!);
      }
      
      // Get connected ASHA's publicId
      String? ashaPublicId;
      if (patient?.connectedAshaId != null) {
        ashaPublicId = await _publicIdService.getPublicIdByUid(patient!.connectedAshaId!);
      }
      
      setState(() {
        _currentUser = appUser;
        _currentPatient = patient;
        _myPublicId = publicId;
        _connectedDoctorPublicId = doctorPublicId;
        _connectedAshaPublicId = ashaPublicId;
      });
      
      // Listen to latest monitoring data
      _firestoreService.getMonitoringDataStream(user.uid).listen((dataList) {
        if (dataList.isNotEmpty) {
          setState(() => _latestData = dataList.first);
        }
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

  Color _getRiskColor(RiskLevel? riskLevel) {
    switch (riskLevel) {
      case RiskLevel.low:
        return AppColors.riskLow;
      case RiskLevel.medium:
        return AppColors.riskMedium;
      case RiskLevel.high:
        return AppColors.riskHigh;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getRiskText(RiskLevel? riskLevel) {
    switch (riskLevel) {
      case RiskLevel.low:
        return 'Normal';
      case RiskLevel.medium:
        return 'Monitor';
      case RiskLevel.high:
        return 'Alert';
      default:
        return 'No Data';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Hello, ${_currentUser?.name ?? 'Mother'}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const DebugConnectionScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        _currentUser?.name.substring(0, 1).toUpperCase() ?? 'M',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentUser?.name ?? 'Mother',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_currentUser?.pregnancyWeek != null)
                            Text('Week ${_currentUser!.pregnancyWeek} of pregnancy'),
                          if (_currentUser?.village != null)
                            Text('Village: ${_currentUser!.village}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Health Status Indicator
            StreamBuilder<List<MonitoringData>>(
              stream: _currentUser != null
                  ? _firestoreService.getMonitoringDataStream(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                String status = 'Normal';
                Color statusColor = AppColors.success;
                IconData statusIcon = Icons.check_circle;
                
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  MonitoringData latest = snapshot.data!.first;
                  if (latest.riskLevel == RiskLevel.high) {
                    status = 'High Risk';
                    statusColor = AppColors.error;
                    statusIcon = Icons.warning;
                  } else if (latest.riskLevel == RiskLevel.medium) {
                    status = 'Warning';
                    statusColor = AppColors.warning;
                    statusIcon = Icons.error_outline;
                  }
                }
                
                return Card(
                  color: statusColor.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(statusIcon, size: 40, color: statusColor),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Health Status',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              status,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),

            // Appointments Section
            StreamBuilder<Map<String, dynamic>?>(
              stream: _currentUser != null
                  ? _firestoreService.getAppointmentForMother(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                print('📊 Appointment snapshot: hasData=${snapshot.hasData}, data=${snapshot.data}');
                
                if (snapshot.hasData && snapshot.data != null) {
                  var appointment = snapshot.data!;
                  print('   Rendering appointment card');
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.calendar_today, color: AppColors.primary),
                              SizedBox(width: 8),
                              Text(
                                'Appointments',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (appointment['nextVisitDate'] != null) ...[
                            Row(
                              children: [
                                const Icon(Icons.event, size: 20, color: AppColors.secondary),
                                const SizedBox(width: 8),
                                Text(
                                  'Next Visit: ${_formatTimestamp(appointment['nextVisitDate'])}',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (appointment['lastVisitSummary'] != null) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.description, size: 20, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Last Visit: ${appointment['lastVisitSummary']}',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (appointment['medicines'] != null) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.medication, size: 20, color: AppColors.accent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Medicines: ${appointment['medicines']}',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            const SizedBox(height: 20),

            // Alerts & Notifications
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _currentUser != null
                  ? _firestoreService.getAlertsForMother(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.notifications_active, color: AppColors.warning),
                          SizedBox(width: 8),
                          Text(
                            'Alerts & Notifications',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...snapshot.data!.take(3).map((alert) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _getAlertColor(alert['type']).withOpacity(0.2),
                              child: Icon(
                                _getAlertIcon(alert['type']),
                                color: _getAlertColor(alert['type']),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              alert['message'] ?? '',
                              style: const TextStyle(fontSize: 14),
                            ),
                            subtitle: alert['timestamp'] != null
                                ? Text(
                                    _formatTimestamp(alert['timestamp']),
                                    style: const TextStyle(fontSize: 12),
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 20),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            // Doctor's Advice Section
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _currentUser != null
                  ? _firestoreService.getDoctorAdviceForMother(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, adviceSnapshot) {
                if (adviceSnapshot.hasData && adviceSnapshot.data!.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Doctor\'s Advice',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...adviceSnapshot.data!.take(3).map((advice) {
                        String message = advice['message'].toString().replaceFirst('Doctor advice: ', '');
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.secondary,
                              child: Icon(Icons.medical_services, color: Colors.white, size: 20),
                            ),
                            title: Text(
                              message,
                              style: const TextStyle(fontSize: 14),
                            ),
                            subtitle: advice['timestamp'] != null
                                ? Text(
                                    _formatTimestamp(advice['timestamp']),
                                    style: const TextStyle(fontSize: 12),
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 20),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            // Big Start Monitoring Button
            Center(
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const WebViewScreen()),
                        );
                      },
                      icon: const Icon(
                        Icons.monitor_heart,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Start Monitoring',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap to measure your health values',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            // My ID Card
            Card(
              color: AppColors.primary.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.badge, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text(
                          'My Patient ID',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _myPublicId ?? 'Loading...',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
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
                    const Text(
                      'Share this ID with your doctor or ASHA worker',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _showDoctorConnectDialog();
                },
                icon: const Icon(Icons.medical_services),
                label: Text(_connectedDoctorPublicId != null 
                    ? 'Connected: $_connectedDoctorPublicId' 
                    : 'Connect with Doctor'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _showAshaConnectDialog();
                },
                icon: const Icon(Icons.health_and_safety),
                label: Text(_connectedAshaPublicId != null 
                    ? 'Connected: $_connectedAshaPublicId' 
                    : 'Connect with ASHA Worker'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const EmergencyScreen()),
                  );
                },
                icon: const Icon(Icons.emergency),
                label: const Text('Emergency Alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      if (timestamp is Timestamp) {
        DateTime dateTime = timestamp.toDate();
        return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return '';
    }
    return '';
  }

  Color _getAlertColor(String? type) {
    switch (type) {
      case 'warning':
        return AppColors.warning;
      case 'critical':
        return AppColors.error;
      case 'info':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }

  IconData _getAlertIcon(String? type) {
    switch (type) {
      case 'warning':
        return Icons.warning_amber;
      case 'critical':
        return Icons.error;
      case 'info':
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }

  void _showDoctorConnectDialog() {
    final TextEditingController doctorIdController = TextEditingController(
      text: _connectedDoctorPublicId ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect with Doctor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the Doctor ID (e.g., doc123):',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: doctorIdController,
              decoration: const InputDecoration(
                labelText: 'Doctor ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.medical_services),
                hintText: 'doc123',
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
              await _updateDoctorConnection(doctorIdController.text.trim());
              Navigator.of(context).pop();
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  void _showAshaConnectDialog() {
    final TextEditingController ashaIdController = TextEditingController(
      text: _connectedAshaPublicId ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect with ASHA Worker'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the ASHA Worker ID (e.g., asha123):',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ashaIdController,
              decoration: const InputDecoration(
                labelText: 'ASHA Worker ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.health_and_safety),
                hintText: 'asha123',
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
              await _updateAshaConnection(ashaIdController.text.trim());
              Navigator.of(context).pop();
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateDoctorConnection(String doctorPublicId) async {
    if (_currentUser == null || doctorPublicId.isEmpty) return;

    try {
      // Use FirestoreService to connect by publicId
      await _firestoreService.connectPatientToDoctor(
        patientId: _currentUser!.id,
        doctorPublicId: doctorPublicId,
      );

      // Reload user data
      await _loadUserData();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Successfully connected with doctor: $doctorPublicId')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to connect: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _updateAshaConnection(String ashaPublicId) async {
    if (_currentUser == null || ashaPublicId.isEmpty) return;

    try {
      // Use FirestoreService to connect by publicId
      await _firestoreService.connectPatientToAsha(
        patientId: _currentUser!.id,
        ashaPublicId: ashaPublicId,
      );

      // Reload user data
      await _loadUserData();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Successfully connected with ASHA worker: $ashaPublicId')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to connect: $e'), backgroundColor: Colors.red),
      );
    }
  }
}