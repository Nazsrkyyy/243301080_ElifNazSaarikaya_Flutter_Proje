import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/entities/local_elevator_entity.dart';
import '../../domain/entities/local_maintenance_report_entity.dart';
import '../../domain/entities/local_op_log_entry.dart';
import '../../domain/entities/local_work_order_entity.dart';
import '../../domain/entities/mirror_operation.dart';
import '../../domain/repositories/local_mirror_repository.dart';
import '../database/offline_database.dart';

final class SqfliteLocalMirrorRepository implements LocalMirrorRepository {
  SqfliteLocalMirrorRepository(this._db);

  final OfflineDatabase _db;

  @override
  Future<List<LocalElevatorEntity>> listElevators() async {
    final rows = await _db.db.query('local_elevators', orderBy: 'updated_at DESC');
    return rows.map(_elevFromRow).toList();
  }

  @override
  Future<List<LocalWorkOrderEntity>> listWorkOrders() async {
    final rows = await _db.db.query('local_work_orders', orderBy: 'updated_at DESC');
    return rows.map(_woFromRow).toList();
  }

  @override
  Future<List<LocalMaintenanceReportEntity>> listMaintenanceReports() async {
    final rows =
        await _db.db.query('local_maintenance_reports', orderBy: 'submitted_at DESC');
    return rows.map(_mrFromRow).toList();
  }

  @override
  Future<void> applyElevatorMirror(MirrorOperation op, LocalElevatorEntity e) async {
    await _db.runInTransaction((txn) async {
      final local = _elevToLocalRow(e);
      switch (op) {
        case MirrorOperation.insert:
        case MirrorOperation.update:
          await txn.insert(
            'local_elevators',
            local,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          break;
        case MirrorOperation.delete:
          await txn.delete('local_elevators', where: 'id = ?', whereArgs: [e.id]);
          break;
      }
      final remotePayload = op == MirrorOperation.delete
          ? jsonEncode({'id': e.id})
          : jsonEncode(_elevToRemoteJson(e));
      await txn.insert('local_oplog', {
        'entity_table': 'elevators',
        'operation': op.name,
        'record_id': e.id,
        'payload': remotePayload,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> applyWorkOrderMirror(MirrorOperation op, LocalWorkOrderEntity e) async {
    await _db.runInTransaction((txn) async {
      final local = _woToLocalRow(e);
      switch (op) {
        case MirrorOperation.insert:
        case MirrorOperation.update:
          await txn.insert(
            'local_work_orders',
            local,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          break;
        case MirrorOperation.delete:
          await txn.delete('local_work_orders', where: 'id = ?', whereArgs: [e.id]);
          break;
      }
      final remotePayload = op == MirrorOperation.delete
          ? jsonEncode({'id': e.id})
          : jsonEncode(_woToRemoteJson(e));
      await txn.insert('local_oplog', {
        'entity_table': 'work_orders',
        'operation': op.name,
        'record_id': e.id,
        'payload': remotePayload,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> applyMaintenanceReportMirror(
    MirrorOperation op,
    LocalMaintenanceReportEntity e,
  ) async {
    await _db.runInTransaction((txn) async {
      final local = _mrToLocalRow(e);
      switch (op) {
        case MirrorOperation.insert:
        case MirrorOperation.update:
          await txn.insert(
            'local_maintenance_reports',
            local,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          break;
        case MirrorOperation.delete:
          await txn.delete('local_maintenance_reports', where: 'id = ?', whereArgs: [e.id]);
          break;
      }
      final remotePayload = op == MirrorOperation.delete
          ? jsonEncode({'id': e.id})
          : jsonEncode(_mrToRemoteJson(e));
      await txn.insert('local_oplog', {
        'entity_table': 'maintenance_reports',
        'operation': op.name,
        'record_id': e.id,
        'payload': remotePayload,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> enqueueRpc(String functionName, Map<String, Object?> params) async {
    final payload = jsonEncode({
      'function': functionName,
      'params': params,
    });
    await _db.insertOpLog(
      entityTable: '_rpc',
      operation: 'invoke',
      recordId: '',
      payloadJson: payload,
    );
  }

  @override
  Future<void> enqueueRemoteMaintenanceInsert(Map<String, Object?> supabaseRow) async {
    final entity = _mrFromSupabaseMap(supabaseRow);
    await applyMaintenanceReportMirror(MirrorOperation.insert, entity);
  }

  @override
  Future<int> pendingOpLogCount() => _db.countOpLog();

  @override
  Future<List<LocalOpLogEntry>> peekOpLogFifo({int limit = 100}) async {
    final rows = await _db.rawOpLogFifo(limit: limit);
    return rows.map(_opFromRow).toList();
  }

  @override
  Future<void> removeOpLogByIds(List<int> ids) => _db.deleteOpLogIds(ids);

  @override
  Future<void> upsertMaintenanceDraft({
    required String id,
    String? elevatorId,
    String? workOrderId,
    required Map<String, Object?> formJson,
    List<Map<String, dynamic>>? signatureStrokes,
  }) {
    return _db.upsertMaintenanceDraft(
      id: id,
      elevatorId: elevatorId,
      workOrderId: workOrderId,
      formJson: formJson,
      signatureStrokes: signatureStrokes,
    );
  }

  @override
  Future<Map<String, Object?>?> getMaintenanceDraft(String id) =>
      _db.getMaintenanceDraft(id);

  @override
  Future<void> appendTelemetrySample({
    String? elevatorId,
    required double vibration,
    double? motorCurrent,
    double? temperature,
  }) {
    return _db.appendTelemetrySample(
      elevatorId: elevatorId,
      vibration: vibration,
      motorCurrent: motorCurrent,
      temperature: temperature,
    );
  }

  @override
  Future<List<double>> recentVibrationSeries({int maxPoints = 40}) {
    return _db.recentVibrationSeries(maxPoints: maxPoints);
  }

  // --- mappers ---

  LocalOpLogEntry _opFromRow(Map<String, Object?> m) {
    return LocalOpLogEntry(
      id: (m['id'] as num).toInt(),
      entityTable: m['entity_table']! as String,
      operation: m['operation']! as String,
      recordId: m['record_id']! as String,
      payloadJson: m['payload']! as String,
      createdAtMs: (m['created_at_ms'] as num).toInt(),
    );
  }

  LocalElevatorEntity _elevFromRow(Map<String, Object?> m) {
    return LocalElevatorEntity(
      id: m['id']! as String,
      uavtCode: m['uavt_code'] as String?,
      nfcUid: m['nfc_uid'] as String?,
      status: m['status']! as String,
      buildingName: m['building_name'] as String?,
      floorCount: m['floor_count'] as int?,
      cabinOccupancyPercentage: (m['cabin_occupancy_percentage'] as num).toDouble(),
      cabinOccupancyUpdatedAt: _parseTs(m['cabin_occupancy_updated_at'] as String?),
      lastPeriodicInspectionAt: _parseTs(m['last_periodic_inspection_at'] as String?),
      nextPeriodicInspectionDueAt: _parseTs(m['next_periodic_inspection_due_at'] as String?),
      periodicInspectionIntervalMonths:
          (m['periodic_inspection_interval_months'] as num?)?.toInt() ?? 12,
      createdAt: DateTime.parse(m['created_at']! as String),
      updatedAt: DateTime.parse(m['updated_at']! as String),
    );
  }

  Map<String, Object?> _elevToLocalRow(LocalElevatorEntity e) {
    return {
      'id': e.id,
      'uavt_code': e.uavtCode,
      'nfc_uid': e.nfcUid,
      'status': e.status,
      'building_name': e.buildingName,
      'floor_count': e.floorCount,
      'cabin_occupancy_percentage': e.cabinOccupancyPercentage,
      'cabin_occupancy_updated_at': e.cabinOccupancyUpdatedAt?.toUtc().toIso8601String(),
      'last_periodic_inspection_at':
          e.lastPeriodicInspectionAt?.toUtc().toIso8601String(),
      'next_periodic_inspection_due_at':
          e.nextPeriodicInspectionDueAt?.toUtc().toIso8601String(),
      'periodic_inspection_interval_months': e.periodicInspectionIntervalMonths,
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, Object?> _elevToRemoteJson(LocalElevatorEntity e) {
    return {
      'id': e.id,
      'uavt_code': e.uavtCode,
      'nfc_uid': e.nfcUid,
      'status': e.status,
      'building_name': e.buildingName,
      'floor_count': e.floorCount,
      'cabin_occupancy_percentage': e.cabinOccupancyPercentage,
      'cabin_occupancy_updated_at': e.cabinOccupancyUpdatedAt?.toUtc().toIso8601String(),
      'last_periodic_inspection_at':
          e.lastPeriodicInspectionAt?.toUtc().toIso8601String(),
      'next_periodic_inspection_due_at':
          e.nextPeriodicInspectionDueAt?.toUtc().toIso8601String(),
      'periodic_inspection_interval_months': e.periodicInspectionIntervalMonths,
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalWorkOrderEntity _woFromRow(Map<String, Object?> m) {
    return LocalWorkOrderEntity(
      id: m['id']! as String,
      elevatorId: m['elevator_id']! as String,
      assignedTechnicianId: m['assigned_technician_id'] as String?,
      title: m['title']! as String,
      description: m['description'] as String?,
      priority: m['priority']! as String,
      status: m['status']! as String,
      scheduledAt: _parseTs(m['scheduled_at'] as String?),
      completedAt: _parseTs(m['completed_at'] as String?),
      createdBy: m['created_by'] as String?,
      createdAt: DateTime.parse(m['created_at']! as String),
      updatedAt: DateTime.parse(m['updated_at']! as String),
    );
  }

  Map<String, Object?> _woToLocalRow(LocalWorkOrderEntity e) {
    return {
      'id': e.id,
      'elevator_id': e.elevatorId,
      'assigned_technician_id': e.assignedTechnicianId,
      'title': e.title,
      'description': e.description,
      'priority': e.priority,
      'status': e.status,
      'scheduled_at': e.scheduledAt?.toUtc().toIso8601String(),
      'completed_at': e.completedAt?.toUtc().toIso8601String(),
      'created_by': e.createdBy,
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, Object?> _woToRemoteJson(LocalWorkOrderEntity e) {
    return {
      'id': e.id,
      'elevator_id': e.elevatorId,
      'assigned_technician_id': e.assignedTechnicianId,
      'title': e.title,
      'description': e.description,
      'priority': e.priority,
      'status': e.status,
      'scheduled_at': e.scheduledAt?.toUtc().toIso8601String(),
      'completed_at': e.completedAt?.toUtc().toIso8601String(),
      'created_by': e.createdBy,
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalMaintenanceReportEntity _mrFromRow(Map<String, Object?> m) {
    return LocalMaintenanceReportEntity(
      id: m['id']! as String,
      workOrderId: m['work_order_id']! as String,
      elevatorId: m['elevator_id']! as String,
      technicianId: m['technician_id']! as String,
      tsEn13015Form:
          jsonDecode(m['ts_en_13015_form']! as String) as Map<String, Object?>,
      biometricSignatureProvider: m['biometric_signature_provider'] as String?,
      biometricSignatureReference: m['biometric_signature_reference'] as String?,
      biometricSignatureHash: m['biometric_signature_hash'] as String?,
      biometricSignedAt: _parseTs(m['biometric_signed_at'] as String?),
      notes: m['notes'] as String?,
      submittedAt: DateTime.parse(m['submitted_at']! as String),
      createdAt: DateTime.parse(m['created_at']! as String),
      updatedAt: DateTime.parse(m['updated_at']! as String),
    );
  }

  Map<String, Object?> _mrToLocalRow(LocalMaintenanceReportEntity e) {
    return {
      'id': e.id,
      'work_order_id': e.workOrderId,
      'elevator_id': e.elevatorId,
      'technician_id': e.technicianId,
      'ts_en_13015_form': jsonEncode(e.tsEn13015Form),
      'biometric_signature_provider': e.biometricSignatureProvider,
      'biometric_signature_reference': e.biometricSignatureReference,
      'biometric_signature_hash': e.biometricSignatureHash,
      'biometric_signed_at': e.biometricSignedAt?.toUtc().toIso8601String(),
      'notes': e.notes,
      'submitted_at': e.submittedAt.toUtc().toIso8601String(),
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, Object?> _mrToRemoteJson(LocalMaintenanceReportEntity e) {
    return {
      'id': e.id,
      'work_order_id': e.workOrderId,
      'elevator_id': e.elevatorId,
      'technician_id': e.technicianId,
      'ts_en_13015_form': e.tsEn13015Form,
      'biometric_signature_provider': e.biometricSignatureProvider,
      'biometric_signature_reference': e.biometricSignatureReference,
      'biometric_signature_hash': e.biometricSignatureHash,
      'biometric_signed_at': e.biometricSignedAt?.toUtc().toIso8601String(),
      'notes': e.notes,
      'submitted_at': e.submittedAt.toUtc().toIso8601String(),
      'created_at': e.createdAt.toUtc().toIso8601String(),
      'updated_at': e.updatedAt.toUtc().toIso8601String(),
    };
  }

  LocalMaintenanceReportEntity _mrFromSupabaseMap(Map<String, Object?> m) {
    final form = m['ts_en_13015_form'];
    return LocalMaintenanceReportEntity(
      id: m['id']! as String,
      workOrderId: m['work_order_id']! as String,
      elevatorId: m['elevator_id']! as String,
      technicianId: m['technician_id']! as String,
      tsEn13015Form: form is Map<String, Object?>
          ? form
          : Map<String, Object?>.from(form as Map),
      biometricSignatureProvider: m['biometric_signature_provider'] as String?,
      biometricSignatureReference: m['biometric_signature_reference'] as String?,
      biometricSignatureHash: m['biometric_signature_hash'] as String?,
      biometricSignedAt: m['biometric_signed_at'] == null
          ? null
          : DateTime.tryParse(m['biometric_signed_at'].toString()),
      notes: m['notes'] as String?,
      submittedAt: DateTime.parse(m['submitted_at']!.toString()),
      createdAt: DateTime.parse(m['created_at']!.toString()),
      updatedAt: DateTime.parse(m['updated_at']!.toString()),
    );
  }

  DateTime? _parseTs(String? s) {
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }
}
