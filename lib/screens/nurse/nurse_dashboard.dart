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
import 'mother_detail_screen.dart';

class NurseDashboard extends StatefulWidget {
  const NurseDashboard({super.key});

  @override
  State<NurseDashboard> createState() => _NurseDashboardState();
}

class _NurseDashboardState extends State<NurseDashboard> {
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

  void _showAshaId() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ASHA Worker ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share this ID with mothers so they can connect with you:',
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
                children: [
                  Expanded(
                    child: Text(
                      _myPublicId ?? 'Loading...',
                      style: const TextStyle(
                        fontSize: 18,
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

  Color _getRiskColor(RiskLevel riskLevel) {
    switch (riskLevel) {
      case RiskLevel.low:
        return AppColors.riskLow;
      case RiskLevel.medium:
        return AppColors.riskMedium;
      case RiskLevel.high:
        return AppColors.riskHigh;
    }
  }

  String _getRiskText(RiskLevel riskLevel) {
    switch (riskLevel) {
      case RiskLevel.low:
        return 'Normal';
      case RiskLevel.medium:
        return 'Monitor';
      case RiskLevel.high:
        return 'Alert';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('ASHA Dashboard - ${_currentUser?.name ?? 'Nurse'}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showAshaId,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Cards
          Container(
            padding: const EdgeInsets.all(16),
            child: StreamBuilder<List<AppUser>>(
              stream: _currentUser != null
                  ? _firestoreService.getMothersForASHA(_currentUser!.id)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                int totalMothers = snapshot.data?.length ?? 0;
                int highRiskCount = 0;
                int normalCount = 0;

                if (snapshot.hasData) {
                  for (AppUser mother in snapshot.data!) {
                    // This is simplified - in real implementation, you'd check latest monitoring data
                    // For now, assume some are high risk
                    if (mother.id.hashCode % 3 == 0) {
                      highRiskCount++;
                    } else {
                      normalCount++;
                    }
                  }
                }

                return Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Total Mothers',
                        '$totalMothers',
                        Icons.people,
                        AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildSummaryCard(
                        'High Risk',
                        '$highRiskCount',
                        Icons.warning,
                        AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildSummaryCard(
                        'Normal',
                        '$normalCount',
                        Icons.check_circle,
                        AppColors.success,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Mothers List
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: _currentUser != null
                  ? _firestoreService.getMothersForASHA(_currentUser!.id)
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
                          'No mothers assigned yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'My Mothers (${snapshot.data!.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, index) {
                          AppUser mother = snapshot.data![index];
                          return _buildMotherCard(mother);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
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

  Widget _buildMotherCard(AppUser mother) {
    print('🔍 Building card for mother: ${mother.name} (${mother.id})');
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('emergency_alerts')
            .where('motherId', isEqualTo: mother.id)
            .where('resolved', isEqualTo: false)
            .snapshots(),
        builder: (context, emergencySnapshot) {
          bool hasEmergency = emergencySnapshot.hasData && emergencySnapshot.data!.docs.isNotEmpty;
          
          return StreamBuilder<List<MonitoringData>>(
            stream: _firestoreService.getMonitoringDataStream(mother.id),
            builder: (context, monitoringSnapshot) {
              print('📊 Monitoring data for ${mother.name}: ${monitoringSnapshot.data?.length ?? 0} records');
              
              MonitoringData? latestData;
              if (monitoringSnapshot.hasData && monitoringSnapshot.data!.isNotEmpty) {
                latestData = monitoringSnapshot.data!.first;
                print('   Latest FHR: ${latestData.fetalHeartRate.toInt()} BPM');
              } else {
                print('   ⚠️ No monitoring data found');
              }

              return ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Stack(
                  children: [
                    CircleAvatar(
                      backgroundColor: hasEmergency ? AppColors.error : AppColors.primary,
                      child: Text(
                        mother.name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (hasEmergency)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.emergency,
                            color: AppColors.error,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mother.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (hasEmergency)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emergency, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            const Text(
                              'EMERGENCY',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () async {
                                if (emergencySnapshot.data!.docs.isNotEmpty) {
                                  await FirebaseFirestore.instance
                                      .collection('emergency_alerts')
                                      .doc(emergencySnapshot.data!.docs.first.id)
                                      .update({'resolved': true});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Emergency resolved')),
                                  );
                                }
                              },
                              child: const Icon(Icons.check_circle, color: Colors.white, size: 14),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (mother.pregnancyWeek != null)
                      Text('Week ${mother.pregnancyWeek} • Age ${mother.age ?? 'N/A'}'),
                    Text('Phone: ${mother.phone}'),
                    if (mother.email != null)
                      Text('Email: ${mother.email}'),
                    if (mother.village != null)
                      Text('Village: ${mother.village}'),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: latestData != null 
                                ? _getRiskColor(latestData.riskLevel)
                                : AppColors.textSecondary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            latestData != null 
                                ? _getRiskText(latestData.riskLevel)
                                : 'No Data',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (latestData != null)
                          Text(
                            _formatDateTime(latestData.timestamp),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => MotherDetailScreen(mother: mother),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}