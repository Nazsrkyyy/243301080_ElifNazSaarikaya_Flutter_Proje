/// Kestirimci bakım uyarısı (sunum).
final class PredictiveAlertUi {
  const PredictiveAlertUi({
    required this.id,
    required this.elevatorId,
    required this.component,
    required this.failureProbability,
    this.estimatedFailureDays,
    required this.acknowledged,
  });

  final String id;
  final String elevatorId;
  final String component;
  final double failureProbability;
  final int? estimatedFailureDays;
  final bool acknowledged;

  factory PredictiveAlertUi.fromRow(Map<String, dynamic> row) {
    return PredictiveAlertUi(
      id: '${row['id']}',
      elevatorId: '${row['elevator_id']}',
      component: row['predicted_component'] as String,
      failureProbability:
          (row['failure_probability_percentage'] as num).toDouble(),
      estimatedFailureDays: row['estimated_failure_days'] as int?,
      acknowledged: row['acknowledged'] as bool? ?? false,
    );
  }
}
