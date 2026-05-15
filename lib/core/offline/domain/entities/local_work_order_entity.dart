/// Yerel iş emri aynası (Supabase `work_orders`).
final class LocalWorkOrderEntity {
  const LocalWorkOrderEntity({
    required this.id,
    required this.elevatorId,
    this.assignedTechnicianId,
    required this.title,
    this.description,
    required this.priority,
    required this.status,
    this.scheduledAt,
    this.completedAt,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String elevatorId;
  final String? assignedTechnicianId;
  final String title;
  final String? description;
  final String priority;
  final String status;
  final DateTime? scheduledAt;
  final DateTime? completedAt;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}
