import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../utils/app_colors.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  bool _isEmergencyActive = false;
  AppUser? _currentUser;
  AppUser? _ashaWorker;
  AppUser? _doctor;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      AppUser? appUser = await _authService.getUser(user.uid);
      setState(() => _currentUser = appUser);
      
      // Load ASHA worker data
      if (appUser?.ashaId != null) {
        AppUser? asha = await _authService.getUser(appUser!.ashaId!);
        setState(() => _ashaWorker = asha);
      }
      
      // Load doctor data
      if (appUser?.doctorId != null) {
        AppUser? doc = await _authService.getUser(appUser!.doctorId!);
        setState(() => _doctor = doc);
      }
    }
  }

  Future<void> _triggerEmergency() async {
    setState(() => _isEmergencyActive = true);
    
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Create emergency alert in database
      await _firestoreService.createEmergencyAlert(
        user.uid,
        'EMERGENCY: Immediate assistance required!',
      );
      
      // Show confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🚨 Emergency alert sent to ASHA worker and doctor'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 3),
        ),
      );
    }
    
    // Reset after 10 seconds
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        setState(() => _isEmergencyActive = false);
      }
    });
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _sendSMS(String phoneNumber, String message) async {
    final Uri launchUri = Uri(
      scheme: 'sms',
      path: phoneNumber,
      queryParameters: {'body': message},
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Emergency Alert'),
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Emergency Status Card
            Card(
              color: _isEmergencyActive ? AppColors.error : AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Icon(
                      _isEmergencyActive ? Icons.emergency : Icons.emergency_outlined,
                      size: 64,
                      color: _isEmergencyActive ? Colors.white : AppColors.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isEmergencyActive ? 'EMERGENCY ACTIVE' : 'Emergency Alert',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _isEmergencyActive ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isEmergencyActive 
                          ? 'Help is on the way. Stay calm.'
                          : 'Tap the button below if you need immediate help',
                      style: TextStyle(
                        fontSize: 16,
                        color: _isEmergencyActive ? Colors.white70 : AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Emergency Button
            if (!_isEmergencyActive)
              SizedBox(
                width: double.infinity,
                height: 80,
                child: ElevatedButton(
                  onPressed: _triggerEmergency,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'EMERGENCY ALERT',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 30),

            // Quick Contact Options
            const Text(
              'Quick Contacts',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Contact Cards
            if (_ashaWorker != null)
              _buildContactCard(
                'ASHA Worker - ${_ashaWorker!.name}',
                _ashaWorker!.phone,
                Icons.local_hospital,
                AppColors.primary,
              )
            else
              _buildContactCard(
                'ASHA Worker',
                'Not Connected',
                Icons.local_hospital,
                AppColors.textSecondary,
              ),
            const SizedBox(height: 10),
            _buildContactCard(
              'Ambulance',
              '108',
              Icons.local_shipping,
              AppColors.error,
            ),
            const SizedBox(height: 10),
            if (_doctor != null)
              _buildContactCard(
                'Doctor - ${_doctor!.name}',
                _doctor!.phone,
                Icons.medical_services,
                AppColors.secondary,
              )
            else
              _buildContactCard(
                'Doctor',
                'Not Connected',
                Icons.medical_services,
                AppColors.textSecondary,
              ),

            const SizedBox(height: 20),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emergency Instructions:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Stay calm and breathe slowly\n'
                    '• If possible, lie down on your left side\n'
                    '• Call your ASHA worker immediately\n'
                    '• If severe, call ambulance (108)\n'
                    '• Keep your pregnancy card ready',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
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

  Widget _buildContactCard(String name, String phone, IconData icon, Color color) {
    bool isConnected = phone != 'Not Connected';
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    phone,
                    style: TextStyle(
                      color: isConnected ? AppColors.textSecondary : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            if (isConnected) ...[
              IconButton(
                onPressed: () => _makeCall(phone),
                icon: const Icon(Icons.call),
                color: AppColors.primary,
              ),
              IconButton(
                onPressed: () => _sendSMS(phone, 'Emergency: I need immediate help. Please assist.'),
                icon: const Icon(Icons.message),
                color: AppColors.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
