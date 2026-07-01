import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/app_colors.dart';
import '../../models/user.dart';
import '../../models/monitoring_data.dart';
import '../../services/firestore_service.dart';

class PatientDetailScreen extends StatefulWidget {
  final AppUser patient;

  const PatientDetailScreen({super.key, required this.patient});

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _adviceController = TextEditingController();

  Future<void> _provideAdvice() async {
    if (_adviceController.text.isEmpty) return;
    
    // Save advice to database
    await _firestoreService.createEmergencyAlert(
      widget.patient.id,
      'Doctor advice: ${_adviceController.text}',
    );
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Advice provided successfully'),
        backgroundColor: AppColors.success,
      ),
    );
    
    _adviceController.clear();
  }

  String _generateDetailedAssessment(List<MonitoringData> data) {
    if (data.isEmpty) return 'No monitoring data available for assessment.';
    
    MonitoringData latest = data.first;
    List<String> findings = [];
    List<String> recommendations = [];
    
    // Fetal Heart Rate Analysis
    if (latest.fetalHeartRate < 110) {
      findings.add('Fetal bradycardia (${latest.fetalHeartRate.toInt()} BPM)');
      recommendations.add('Immediate fetal monitoring and possible delivery');
    } else if (latest.fetalHeartRate > 160) {
      findings.add('Fetal tachycardia (${latest.fetalHeartRate.toInt()} BPM)');
      recommendations.add('Evaluate for maternal fever, infection, or fetal distress');
    }
    
    // Blood Pressure Analysis
    if (latest.systolicBP > 140 || latest.diastolicBP > 90) {
      findings.add('Hypertension (${latest.systolicBP.toInt()}/${latest.diastolicBP.toInt()} mmHg)');
      recommendations.add('Monitor for preeclampsia, consider antihypertensive therapy');
    }
    
    // Contraction Analysis
    if (latest.contractions > 5) {
      findings.add('Frequent uterine contractions (${latest.contractions}/10min)');
      recommendations.add('Assess for preterm labor, consider tocolytic therapy');
    }
    
    // Trend Analysis
    if (data.length > 5) {
      List<double> recentFHR = data.take(5).map((d) => d.fetalHeartRate).toList();
      double avgFHR = recentFHR.reduce((a, b) => a + b) / recentFHR.length;
      
      if (avgFHR < 120 || avgFHR > 150) {
        findings.add('Concerning FHR trend (avg: ${avgFHR.toInt()} BPM)');
        recommendations.add('Continuous fetal monitoring recommended');
      }
    }
    
    String assessment = '';
    if (findings.isNotEmpty) {
      assessment += 'Clinical Findings:\n${findings.map((f) => '• $f').join('\n')}\n\n';
    }
    if (recommendations.isNotEmpty) {
      assessment += 'Recommendations:\n${recommendations.map((r) => '• $r').join('\n')}';
    }
    
    if (assessment.isEmpty) {
      assessment = 'All parameters within normal limits. Continue routine antenatal care.';
    }
    
    return assessment;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Patient: ${widget.patient.name}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<MonitoringData>>(
        stream: _firestoreService.getMonitoringDataStream(widget.patient.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          List<MonitoringData> monitoringData = snapshot.data ?? [];
          MonitoringData? latestData = monitoringData.isNotEmpty ? monitoringData.first : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Patient Summary Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: AppColors.error,
                              child: Text(
                                widget.patient.name.substring(0, 1).toUpperCase(),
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
                                    widget.patient.name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (widget.patient.age != null)
                                    Text('Age: ${widget.patient.age} years'),
                                  if (widget.patient.pregnancyWeek != null)
                                    Text('Gestational Age: ${widget.patient.pregnancyWeek} weeks'),
                                  if (widget.patient.village != null)
                                    Text('Location: ${widget.patient.village}'),
                                  Text('Phone: ${widget.patient.phone}'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (latestData != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _getRiskColor(latestData.riskLevel).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _getRiskColor(latestData.riskLevel)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  latestData.riskLevel == RiskLevel.high ? Icons.warning : Icons.check_circle,
                                  color: _getRiskColor(latestData.riskLevel),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _getRiskText(latestData.riskLevel),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _getRiskColor(latestData.riskLevel),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.textSecondary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.textSecondary),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline, color: AppColors.textSecondary),
                                SizedBox(width: 8),
                                Text(
                                  'No Data Available',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // AI Clinical Assessment
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.psychology, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'AI Clinical Assessment',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _generateDetailedAssessment(monitoringData),
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Current Vitals
                if (latestData != null) ...[
                  const Text(
                    'Current Vitals',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: [
                      _buildVitalCard(
                        'Fetal Heart Rate',
                        '${latestData.fetalHeartRate.toInt()} BPM',
                        Icons.favorite,
                        _getFHRColor(latestData.fetalHeartRate),
                        'Normal: 110-160 BPM',
                      ),
                      _buildVitalCard(
                        'Blood Pressure',
                        '${latestData.systolicBP.toInt()}/${latestData.diastolicBP.toInt()}',
                        Icons.bloodtype,
                        _getBPColor(latestData.systolicBP, latestData.diastolicBP),
                        'Normal: <140/90 mmHg',
                      ),
                      _buildVitalCard(
                        'Maternal Pulse',
                        '${latestData.maternalPulse.toInt()} BPM',
                        Icons.monitor_heart,
                        AppColors.primary,
                        'Normal: 60-100 BPM',
                      ),
                      _buildVitalCard(
                        'Contractions',
                        '${latestData.contractions}/10min',
                        Icons.timeline,
                        latestData.contractions > 5 ? AppColors.error : AppColors.success,
                        'Normal: <5/10min',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // Trends Chart
                if (monitoringData.length > 1) ...[
                  const Text(
                    'Vital Signs Trend (Last 24 Hours)',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        height: 250,
                        child: LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: true),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 40,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      value.toInt().toString(),
                                      style: const TextStyle(fontSize: 12),
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: true),
                            lineBarsData: [
                              // Fetal Heart Rate
                              LineChartBarData(
                                spots: monitoringData
                                    .take(20)
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((entry) => FlSpot(
                                          entry.key.toDouble(),
                                          entry.value.fetalHeartRate,
                                        ))
                                    .toList(),
                                isCurved: true,
                                color: AppColors.accent,
                                barWidth: 2,
                                dotData: const FlDotData(show: false),
                              ),
                              // Systolic BP
                              LineChartBarData(
                                spots: monitoringData
                                    .take(20)
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((entry) => FlSpot(
                                          entry.key.toDouble(),
                                          entry.value.systolicBP,
                                        ))
                                    .toList(),
                                isCurved: true,
                                color: AppColors.error,
                                barWidth: 2,
                                dotData: const FlDotData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Provide Advice Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Provide Medical Advice',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _adviceController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Enter your medical advice and recommendations...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _provideAdvice,
                            icon: const Icon(Icons.send),
                            label: const Text('Send Advice'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        ),
      );
  }

  Widget _buildVitalCard(String title, String value, IconData icon, Color color, String normalRange) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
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
            const SizedBox(height: 4),
            Text(
              normalRange,
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Color _getFHRColor(double fhr) {
    if (fhr < 110 || fhr > 160) return AppColors.error;
    if (fhr < 120 || fhr > 150) return AppColors.warning;
    return AppColors.success;
  }

  Color _getBPColor(double systolic, double diastolic) {
    if (systolic > 140 || diastolic > 90) return AppColors.error;
    if (systolic > 130 || diastolic > 85) return AppColors.warning;
    return AppColors.success;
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
        return 'High Risk';
    }
  }
}
