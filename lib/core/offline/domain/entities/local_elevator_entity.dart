/// Yerel asansör aynası (Supabase `elevators` ile uyumlu alanlar).
final class LocalElevatorEntity {
  const LocalElevatorEntity({
    required this.id,
    this.uavtCode,
    this.nfcUid,
    required this.status,
    this.buildingName,
    this.floorCount,
    required this.cabinOccupancyPercentage,
    this.cabinOccupancyUpdatedAt,
    this.lastPeriodicInspectionAt,
    this.nextPeriodicInspectionDueAt,
    this.periodicInspectionIntervalMonths = 12,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? uavtCode;
  final String? nfcUid;
  final String status;
  final String? buildingName;
  final int? floorCount;
  final double cabinOccupancyPercentage;
  final DateTime? cabinOccupancyUpdatedAt;
  final DateTime? lastPeriodicInspectionAt;
  final DateTime? nextPeriodicInspectionDueAt;
  final int periodicInspectionIntervalMonths;
  final DateTime createdAt;
  final DateTime updatedAt;
}
