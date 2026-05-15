import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/bootstrap/app_bootstrap.dart';
import '../offline/domain/entities/local_elevator_entity.dart';
import '../offline/domain/entities/local_work_order_entity.dart';
import '../offline/domain/entities/mirror_operation.dart';
import '../offline/infrastructure/providers/offline_providers.dart';
import 'supabase_field_service.dart';

final fieldOperationsRepositoryProvider = Provider<FieldOperationsRepository>((ref) {
  return FieldOperationsRepository(ref);
});

final supabaseFieldServiceProvider = Provider<SupabaseFieldService>((ref) {
  return SupabaseFieldService();
});

/// Saha: Supabase doğrudan; yalnızca Supabase kapalıyken yerel SQLite.
final class FieldOperationsRepository {
  FieldOperationsRepository(this._ref);

  final Ref _ref;

  SupabaseFieldService get _supabase => _ref.read(supabaseFieldServiceProvider);

  Future<void> insertElevator({
    required String serialNumber,
    String? buildingName,
    int intervalMonths = 12,
    DateTime? lastInspection,
    DateTime? nextDue,
    String? nfcUid,
  }) async {
    final now = DateTime.now().toUtc();
    final id = const Uuid().v4();
    DateTime? last = lastInspection?.toUtc();
    DateTime? next = nextDue?.toUtc();
    if (next == null && last != null) {
      next = DateTime.utc(last.year, last.month + intervalMonths, last.day);
    }

    if (isSupabaseConfigured) {
      await _supabase.insertElevator({
        'id': id,
        'uavt_code': serialNumber.trim(),
        'nfc_uid': nfcUid?.trim(),
        'status': 'operational',
        'building_name': buildingName?.trim().isEmpty == true ? null : buildingName?.trim(),
        'floor_count': null,
        'cabin_occupancy_percentage': 0,
        'last_periodic_inspection_at': last?.toIso8601String(),
        'next_periodic_inspection_due_at': next?.toIso8601String(),
        'periodic_inspection_interval_months': intervalMonths,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      return;
    }

    final entity = LocalElevatorEntity(
      id: id,
      uavtCode: serialNumber.trim(),
      nfcUid: nfcUid?.trim(),
      status: 'operational',
      buildingName: buildingName?.trim().isEmpty == true ? null : buildingName?.trim(),
      floorCount: null,
      cabinOccupancyPercentage: 0,
      cabinOccupancyUpdatedAt: null,
      lastPeriodicInspectionAt: last,
      nextPeriodicInspectionDueAt: next,
      periodicInspectionIntervalMonths: intervalMonths,
      createdAt: now,
      updatedAt: now,
    );
    await _ref.read(localMirrorRepositoryProvider).applyElevatorMirror(
          MirrorOperation.insert,
          entity,
        );
  }

  Future<void> insertWorkOrder({
    required String elevatorId,
    required String title,
    String? description,
    String priority = 'normal',
  }) async {
    final now = DateTime.now().toUtc();
    final id = const Uuid().v4();

    if (isSupabaseConfigured) {
      await _supabase.insertWorkOrder({
        'id': id,
        'elevator_id': elevatorId,
        'title': title.trim(),
        'description': description?.trim().isEmpty == true ? null : description?.trim(),
        'priority': priority,
        'status': 'open',
        'scheduled_at': null,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      return;
    }

    final wo = LocalWorkOrderEntity(
      id: id,
      elevatorId: elevatorId,
      assignedTechnicianId: null,
      title: title.trim(),
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      priority: priority,
      status: 'open',
      scheduledAt: null,
      completedAt: null,
      createdBy: null,
      createdAt: now,
      updatedAt: now,
    );
    await _ref.read(localMirrorRepositoryProvider).applyWorkOrderMirror(
          MirrorOperation.insert,
          wo,
        );
  }

  Future<void> bindNfcToElevator({
    required String elevatorId,
    required String nfcUid,
  }) async {
    if (isSupabaseConfigured) {
      await _supabase.updateElevatorNfc(elevatorId, nfcUid);
      return;
    }

    final list = await _ref.read(localMirrorRepositoryProvider).listElevators();
    LocalElevatorEntity? existing;
    for (final e in list) {
      if (e.id == elevatorId) {
        existing = e;
        break;
      }
    }
    if (existing == null) return;

    final updated = LocalElevatorEntity(
      id: existing.id,
      uavtCode: existing.uavtCode,
      nfcUid: nfcUid.trim(),
      status: existing.status,
      buildingName: existing.buildingName,
      floorCount: existing.floorCount,
      cabinOccupancyPercentage: existing.cabinOccupancyPercentage,
      cabinOccupancyUpdatedAt: existing.cabinOccupancyUpdatedAt,
      lastPeriodicInspectionAt: existing.lastPeriodicInspectionAt,
      nextPeriodicInspectionDueAt: existing.nextPeriodicInspectionDueAt,
      periodicInspectionIntervalMonths: existing.periodicInspectionIntervalMonths,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    await _ref.read(localMirrorRepositoryProvider).applyElevatorMirror(
          MirrorOperation.update,
          updated,
        );
  }
}
