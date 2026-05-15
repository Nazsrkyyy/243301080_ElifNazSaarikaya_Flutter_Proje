/// Yerel bakım raporu aynası (Supabase `maintenance_reports`).
final class LocalMaintenanceReportEntity {
  const LocalMaintenanceReportEntity({
    required this.id,
    required this.workOrderId,
    required this.elevatorId,
    required this.technicianId,
    required this.tsEn13015Form,
    this.biometricSignatureProvider,
    this.biometricSignatureReference,
    this.biometricSignatureHash,
    this.biometricSignedAt,
    this.notes,
    required this.submittedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String workOrderId;
  final String elevatorId;
  final String technicianId;
  final Map<String, Object?> tsEn13015Form;
  final String? biometricSignatureProvider;
  final String? biometricSignatureReference;
  final String? biometricSignatureHash;
  final DateTime? biometricSignedAt;
  final String? notes;
  final DateTime submittedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}
