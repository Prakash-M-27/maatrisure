enum RiskLevel { low, medium, high }

class MonitoringData {
  final String id;
  final String motherId;
  final double fetalHeartRate;
  final int fetalMovement;
  final double maternalPulse;
  final double systolicBP;
  final double diastolicBP;
  final int contractions;
  final RiskLevel riskLevel;
  final DateTime timestamp;

  MonitoringData({
    required this.id,
    required this.motherId,
    required this.fetalHeartRate,
    required this.fetalMovement,
    required this.maternalPulse,
    required this.systolicBP,
    required this.diastolicBP,
    required this.contractions,
    required this.riskLevel,
    required this.timestamp,
  });

  factory MonitoringData.fromMap(Map<String, dynamic> map) {
    return MonitoringData(
      id: map['id'] ?? '',
      motherId: map['motherId'] ?? '',
      fetalHeartRate: (map['fetalHeartRate'] ?? 0).toDouble(),
      fetalMovement: map['fetalMovement'] ?? 0,
      maternalPulse: (map['maternalPulse'] ?? 0).toDouble(),
      systolicBP: (map['systolicBP'] ?? 0).toDouble(),
      diastolicBP: (map['diastolicBP'] ?? 0).toDouble(),
      contractions: map['contractions'] ?? 0,
      riskLevel: RiskLevel.values.firstWhere(
        (e) => e.toString() == 'RiskLevel.${map['riskLevel']}',
        orElse: () => RiskLevel.low,
      ),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'motherId': motherId,
      'fetalHeartRate': fetalHeartRate,
      'fetalMovement': fetalMovement,
      'maternalPulse': maternalPulse,
      'systolicBP': systolicBP,
      'diastolicBP': diastolicBP,
      'contractions': contractions,
      'riskLevel': riskLevel.toString().split('.').last,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}