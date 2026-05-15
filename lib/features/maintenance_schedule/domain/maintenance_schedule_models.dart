/// Açık veya devam eden iş emri (liste kartı).
final class WorkOrderScheduleItem {
  const WorkOrderScheduleItem({
    required this.id,
    required this.elevatorId,
    required this.title,
    required this.status,
    required this.priority,
    this.buildingName,
    this.scheduledAt,
    this.description,
  });

  final String id;
  final String elevatorId;
  final String title;
  final String status;
  final String priority;
  final String? buildingName;
  final DateTime? scheduledAt;
  final String? description;
}

/// Periyodik bakım süresi özeti (asansör bazlı).
final class PeriodicDueItem {
  const PeriodicDueItem({
    required this.elevatorId,
    required this.buildingName,
    required this.status,
    this.lastInspectionAt,
    this.nextDueAt,
    required this.intervalMonths,
  });

  final String elevatorId;
  final String buildingName;
  final String status;
  final DateTime? lastInspectionAt;
  final DateTime? nextDueAt;
  final int intervalMonths;
}

/// Son gönderilen bakım raporu özeti.
final class RecentReportItem {
  const RecentReportItem({
    required this.id,
    required this.workOrderId,
    required this.elevatorId,
    required this.buildingName,
    required this.submittedAt,
  });

  final String id;
  final String workOrderId;
  final String elevatorId;
  final String buildingName;
  final DateTime submittedAt;
}
