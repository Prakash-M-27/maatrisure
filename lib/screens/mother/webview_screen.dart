import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/app_colors.dart';
import '../../services/firestore_service.dart';
import 'dart:math';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  bool _isGenerating = false;

  Future<void> _launchURL() async {
    User? user = FirebaseAuth.instance.currentUser;
    final String motherId = user?.uid ?? '';
    final Uri url = Uri.parse('https://maatrisure.netlify.app/?motherId=$motherId');
    if (!await launchUrl(url, mode: LaunchMode.inAppWebView)) {
      throw Exception('Could not launch $url');
    }
  }

  Future<void> _generateTestData() async {
    setState(() => _isGenerating = true);
    
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      Random random = Random();
      
      double fetalHeartRate = 120 + random.nextDouble() * 40;
      int fetalMovement = 8 + random.nextInt(5);
      double maternalPulse = 70 + random.nextDouble() * 20;
      double systolicBP = 110 + random.nextDouble() * 20;
      double diastolicBP = 70 + random.nextDouble() * 15;
      int contractions = random.nextInt(4);
      
      int riskScore = 0;
      if (fetalHeartRate < 110 || fetalHeartRate > 160) riskScore += 2;
      else if (fetalHeartRate < 120 || fetalHeartRate > 150) riskScore += 1;
      if (systolicBP > 140 || diastolicBP > 90) riskScore += 2;
      else if (systolicBP > 130 || diastolicBP > 85) riskScore += 1;
      if (contractions > 5) riskScore += 2;
      else if (contractions > 3) riskScore += 1;
      
      String riskLevel = riskScore >= 4 ? 'high' : riskScore >= 2 ? 'medium' : 'low';
      
      try {
        await _firestoreService.addMonitoringDataAuto(user.uid, {
          'fetalHeartRate': fetalHeartRate,
          'fetalMovement': fetalMovement,
          'maternalPulse': maternalPulse,
          'systolicBP': systolicBP,
          'diastolicBP': diastolicBP,
          'contractions': contractions,
          'riskLevel': riskLevel,
        });
        
        print('✅ Data saved for motherId: ${user.uid}');
        print('   FHR: ${fetalHeartRate.toInt()}, Risk: $riskLevel');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Data saved! FHR: ${fetalHeartRate.toInt()} BPM, Risk: $riskLevel'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
          ),
        );
      } catch (e) {
        print('❌ Error saving data: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    
    setState(() => _isGenerating = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Measure Health Values'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.monitor_heart,
              size: 80,
              color: AppColors.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              'Health Monitoring',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _launchURL,
              icon: const Icon(Icons.open_in_browser),
              label: const Text('Open Monitoring Portal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'OR',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isGenerating ? null : _generateTestData,
              icon: _isGenerating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.science),
              label: Text(_isGenerating ? 'Generating...' : 'Generate Test Data'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Test data will be visible to your connected ASHA worker and doctor',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
