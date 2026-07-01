import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/app_colors.dart';
import '../../models/user.dart';
import '../../models/monitoring_data.dart';
import '../../services/firestore_service.dart';

class MotherDetailScreen extends StatefulWidget {
  final AppUser mother;

  const MotherDetailScreen({super.key, required this.mother});

  @override
  State<MotherDetailScreen> createState() => _MotherDetailScreenState();
}

class _MotherDetailScreenState extends State<MotherDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();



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
        title: Text(widget.mother.name),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<MonitoringData>>(
        stream: _firestoreService.getMonitoringDataStream(widget.mother.id),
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
                // Patient Info Card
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
                              backgroundColor: AppColors.primary,
                              child: Text(
                                widget.mother.name.substring(0, 1).toUpperCase(),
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
                                    widget.mother.name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (widget.mother.age != null)
                                    Text('Age: ${widget.mother.age} years'),
                                  if (widget.mother.pregnancyWeek != null)
                                    Text('Pregnancy: Week ${widget.mother.pregnancyWeek}'),
                                  if (widget.mother.village != null)
                                    Text('Village: ${widget.mother.village}'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (latestData != null) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Text(
                                'Current Status: ',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getRiskColor(latestData.riskLevel),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _getRiskText(latestData.riskLevel),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Latest Readings
                if (latestData != null) ...[
                  const Text(
                    'Latest Readings',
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
                      _buildMetricCard(
                        'Fetal Heart Rate',
                        '${latestData.fetalHeartRate.toInt()} BPM',
                        Icons.favorite,
                        AppColors.accent,
                      ),
                      _buildMetricCard(
                        'Fetal Movement',
                        '${latestData.fetalMovement} /hr',
                        Icons.child_care,
                        AppColors.secondary,
                      ),
                      _buildMetricCard(
                        'Maternal Pulse',
                        '${latestData.maternalPulse.toInt()} BPM',
                        Icons.monitor_heart,
                        AppColors.primary,
                      ),
                      _buildMetricCard(
                        'Blood Pressure',
                        '${latestData.systolicBP.toInt()}/${latestData.diastolicBP.toInt()}',
                        Icons.bloodtype,
                        AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // Trend Chart
                if (monitoringData.length > 1) ...[
                  const Text(
                    'Fetal Heart Rate Trend',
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
                        height: 200,
                        child: LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: true),
                            titlesData: const FlTitlesData(show: false),
                            borderData: FlBorderData(show: true),
                            lineBarsData: [
                              LineChartBarData(
                                spots: monitoringData
                                    .take(10)
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((entry) => FlSpot(
                                          entry.key.toDouble(),
                                          entry.value.fetalHeartRate,
                                        ))
                                    .toList(),
                                isCurved: true,
                                color: AppColors.primary,
                                barWidth: 3,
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

                // History
                const Text(
                  'Recent History',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...monitoringData.take(5).map((data) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getRiskColor(data.riskLevel),
                          child: const Icon(
                            Icons.monitor_heart,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(_getRiskText(data.riskLevel)),
                        subtitle: Text(
                          'FHR: ${data.fetalHeartRate.toInt()} BPM • '
                          'BP: ${data.systolicBP.toInt()}/${data.diastolicBP.toInt()}',
                        ),
                        trailing: Text(
                          _formatDateTime(data.timestamp),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )).toList(),

                if (monitoringData.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.timeline,
                            size: 64,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No monitoring data available',
                            style: TextStyle(
                              fontSize: 18,
                              color: AppColors.textSecondary,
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

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                fontSize: 16,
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
}