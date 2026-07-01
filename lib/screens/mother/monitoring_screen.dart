import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:math';
import '../../utils/app_colors.dart';
import '../../models/monitoring_data.dart';
import '../../services/firestore_service.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  Timer? _monitoringTimer;
  bool _isMonitoring = false;
  
  // Simulated sensor data
  double _fetalHeartRate = 140.0;
  int _fetalMovement = 8;
  double _maternalPulse = 75.0;
  double _systolicBP = 120.0;
  double _diastolicBP = 80.0;
  int _contractions = 0;

  @override
  void dispose() {
    _monitoringTimer?.cancel();
    super.dispose();
  }

  void _startMonitoring() {
    setState(() => _isMonitoring = true);
    
    _monitoringTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _updateSensorData();
      _saveMonitoringData();
    });
  }

  void _stopMonitoring() {
    _monitoringTimer?.cancel();
    setState(() => _isMonitoring = false);
  }

  void _updateSensorData() {
    final random = Random();
    
    setState(() {
      // Simulate realistic variations in health metrics
      _fetalHeartRate = 130 + random.nextDouble() * 40; // 130-170 BPM
      _fetalMovement = 5 + random.nextInt(10); // 5-15 movements/hour
      _maternalPulse = 70 + random.nextDouble() * 20; // 70-90 BPM
      _systolicBP = 110 + random.nextDouble() * 30; // 110-140 mmHg
      _diastolicBP = 70 + random.nextDouble() * 20; // 70-90 mmHg
      _contractions = random.nextInt(3); // 0-2 contractions
    });
  }

  Future<void> _saveMonitoringData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      RiskLevel riskLevel = _calculateRiskLevel();
      
      MonitoringData data = MonitoringData(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        motherId: user.uid,
        fetalHeartRate: _fetalHeartRate,
        fetalMovement: _fetalMovement,
        maternalPulse: _maternalPulse,
        systolicBP: _systolicBP,
        diastolicBP: _diastolicBP,
        contractions: _contractions,
        riskLevel: riskLevel,
        timestamp: DateTime.now(),
      );
      
      await _firestoreService.addMonitoringData(data);
    }
  }

  RiskLevel _calculateRiskLevel() {
    // Simple risk calculation based on thresholds
    if (_fetalHeartRate < 110 || _fetalHeartRate > 160 ||
        _systolicBP > 140 || _diastolicBP > 90 ||
        _contractions > 5) {
      return RiskLevel.high;
    } else if (_fetalHeartRate < 120 || _fetalHeartRate > 150 ||
               _systolicBP > 130 || _diastolicBP > 85) {
      return RiskLevel.medium;
    }
    return RiskLevel.low;
  }

  Color _getValueColor(String metric, double value) {
    switch (metric) {
      case 'fhr':
        if (value < 110 || value > 160) return AppColors.riskHigh;
        if (value < 120 || value > 150) return AppColors.riskMedium;
        return AppColors.riskLow;
      case 'bp_sys':
        if (value > 140) return AppColors.riskHigh;
        if (value > 130) return AppColors.riskMedium;
        return AppColors.riskLow;
      case 'bp_dia':
        if (value > 90) return AppColors.riskHigh;
        if (value > 85) return AppColors.riskMedium;
        return AppColors.riskLow;
      default:
        return AppColors.textPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Health Monitoring'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Status Card
            Card(
              color: _isMonitoring ? AppColors.riskLow : AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      _isMonitoring ? Icons.monitor_heart : Icons.heart_broken,
                      size: 32,
                      color: _isMonitoring ? Colors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isMonitoring ? 'Monitoring Active' : 'Monitoring Stopped',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _isMonitoring ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _isMonitoring ? 'Real-time data collection' : 'Tap start to begin',
                            style: TextStyle(
                              color: _isMonitoring ? Colors.white70 : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Metrics Display
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _buildMetricCard(
                    'Fetal Heart Rate',
                    '${_fetalHeartRate.toInt()} BPM',
                    Icons.favorite,
                    _getValueColor('fhr', _fetalHeartRate),
                  ),
                  _buildMetricCard(
                    'Fetal Movement',
                    '$_fetalMovement /hr',
                    Icons.child_care,
                    AppColors.secondary,
                  ),
                  _buildMetricCard(
                    'Maternal Pulse',
                    '${_maternalPulse.toInt()} BPM',
                    Icons.monitor_heart,
                    AppColors.primary,
                  ),
                  _buildMetricCard(
                    'Blood Pressure',
                    '${_systolicBP.toInt()}/${_diastolicBP.toInt()}',
                    Icons.bloodtype,
                    _getValueColor('bp_sys', _systolicBP),
                  ),
                  _buildMetricCard(
                    'Contractions',
                    '$_contractions /10min',
                    Icons.timeline,
                    _contractions > 5 ? AppColors.riskHigh : AppColors.textPrimary,
                  ),
                  _buildMetricCard(
                    'Risk Level',
                    _getRiskText(_calculateRiskLevel()),
                    Icons.warning,
                    _getRiskColor(_calculateRiskLevel()),
                  ),
                ],
              ),
            ),

            // Control Button
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isMonitoring ? _stopMonitoring : _startMonitoring,
                icon: Icon(_isMonitoring ? Icons.stop : Icons.play_arrow),
                label: Text(_isMonitoring ? 'Stop Monitoring' : 'Start Monitoring'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isMonitoring ? AppColors.error : AppColors.primary,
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
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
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
}