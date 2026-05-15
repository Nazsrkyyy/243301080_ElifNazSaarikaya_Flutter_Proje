import '../entities/local_elevator_entity.dart';
import '../entities/local_maintenance_report_entity.dart';
import '../entities/local_op_log_entry.dart';
import '../entities/local_work_order_entity.dart';
import '../entities/mirror_operation.dart';

/// Yerel ayna tabloları + `local_oplog` kuyruğu (Application katmanı bunu çağırır).
abstract class LocalMirrorRepository {
  Future<List<LocalElevatorEntity>> listElevators();
  Future<List<LocalWorkOrderEntity>> listWorkOrders();
  Future<List<LocalMaintenanceReportEntity>> listMaintenanceReports();

  /// Önce yerel tabloya yazar, ardından aynı transaction içinde `local_oplog` ekler.
  Future<void> applyElevatorMirror(MirrorOperation op, LocalElevatorEntity entity);
  Future<void> applyWorkOrderMirror(MirrorOperation op, LocalWorkOrderEntity entity);
  Future<void> applyMaintenanceReportMirror(
    MirrorOperation op,
    LocalMaintenanceReportEntity entity,
  );

  /// Uzakta yalnızca RPC çalıştırılacak işler (ör. uyarı onayı).
  Future<void> enqueueRpc(String functionName, Map<String, Object?> params);

  /// Doğrudan Supabase insert map’i ile kuyruk (form gönderimi).
  Future<void> enqueueRemoteMaintenanceInsert(Map<String, Object?> supabaseRow);

  Future<int> pendingOpLogCount();
  Future<List<LocalOpLogEntry>> peekOpLogFifo({int limit});
  Future<void> removeOpLogByIds(List<int> ids);

  // --- Mevcut yardımcı tablolar (telemetri / taslak) ---
  Future<void> upsertMaintenanceDraft({
    required String id,
    String? elevatorId,
    String? workOrderId,
    required Map<String, Object?> formJson,
    List<Map<String, dynamic>>? signatureStrokes,
  });
  Future<Map<String, Object?>?> getMaintenanceDraft(String id);
  Future<void> appendTelemetrySample({
    String? elevatorId,
    required double vibration,
    double? motorCurrent,
    double? temperature,
  });
  Future<List<double>> recentVibrationSeries({int maxPoints});
}
