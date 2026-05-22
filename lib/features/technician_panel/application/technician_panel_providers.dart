import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/offline/domain/entities/local_elevator_entity.dart';
import '../../../core/offline/domain/entities/local_work_order_entity.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';

const _elevatorSelect =
    'id, uavt_code, nfc_uid, status, building_name, floor_count, '
    'cabin_occupancy_percentage, cabin_occupancy_updated_at, '
    'last_periodic_inspection_at, next_periodic_inspection_due_at, '
    'periodic_inspection_interval_months, created_at, updated_at';

const _elevatorSelectBase =
    'id, uavt_code, nfc_uid, status, building_name, floor_count, '
    'cabin_occupancy_percentage, cabin_occupancy_updated_at, created_at, updated_at';

LocalElevatorEntity _elevFromRow(Map<String, dynamic> m) {
  DateTime? ts(String? s) =>
      s == null || s.isEmpty ? null : DateTime.tryParse(s)?.toLocal();
  return LocalElevatorEntity(
    id: '${m['id']}',
    uavtCode: m['uavt_code'] as String?,
    nfcUid: m['nfc_uid'] as String?,
    status: m['status'] as String? ?? 'operational',
    buildingName: m['building_name'] as String?,
    floorCount: (m['floor_count'] as num?)?.toInt(),
    cabinOccupancyPercentage: (m['cabin_occupancy_percentage'] as num?)?.toDouble() ?? 0,
    cabinOccupancyUpdatedAt: ts(m['cabin_occupancy_updated_at'] as String?),
    lastPeriodicInspectionAt: ts(m['last_periodic_inspection_at'] as String?),
    nextPeriodicInspectionDueAt: ts(m['next_periodic_inspection_due_at'] as String?),
    periodicInspectionIntervalMonths:
        (m['periodic_inspection_interval_months'] as num?)?.toInt() ?? 12,
    createdAt: DateTime.parse(m['created_at'].toString()),
    updatedAt: DateTime.parse(m['updated_at'].toString()),
  );
}

LocalWorkOrderEntity _woFromRow(Map<String, dynamic> m) {
  DateTime? ts(String? s) =>
      s == null || s.isEmpty ? null : DateTime.tryParse(s)?.toLocal();
  return LocalWorkOrderEntity(
    id: '${m['id']}',
    elevatorId: '${m['elevator_id']}',
    assignedTechnicianId: m['assigned_technician_id'] as String?,
    title: m['title'] as String? ?? 'İş emri',
    description: m['description'] as String?,
    priority: m['priority'] as String? ?? 'normal',
    status: m['status'] as String? ?? 'open',
    scheduledAt: ts(m['scheduled_at'] as String?),
    completedAt: ts(m['completed_at'] as String?),
    createdBy: m['created_by'] as String?,
    createdAt: DateTime.parse(m['created_at'].toString()),
    updatedAt: DateTime.parse(m['updated_at'].toString()),
  );
}

Future<List<dynamic>> _fetchElevators(SupabaseClient client) async {
  try {
    return await client
        .from('elevators')
        .select(_elevatorSelect)
        .order('updated_at', ascending: false)
        .limit(100) as List<dynamic>;
  } catch (e) {
    if (!e.toString().contains('last_periodic_inspection')) rethrow;
    return await client
        .from('elevators')
        .select(_elevatorSelectBase)
        .order('updated_at', ascending: false)
        .limit(100) as List<dynamic>;
  }
}

final sahaElevatorsProvider =
    FutureProvider.autoDispose<List<LocalElevatorEntity>>((ref) async {
  if (!isSupabaseConfigured) {
    return ref.read(localMirrorRepositoryProvider).listElevators();
  }
  final rows = await _fetchElevators(Supabase.instance.client);
  return rows
      .map((e) => _elevFromRow(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final sahaWorkOrdersProvider =
    FutureProvider.autoDispose<List<LocalWorkOrderEntity>>((ref) async {
  if (!isSupabaseConfigured) {
    return ref.read(localMirrorRepositoryProvider).listWorkOrders();
  }
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  var query = client.from('work_orders').select();
  if (uid != null) {
    final userRow = await client.from('users').select('role').eq('id', uid).maybeSingle();
    final role = userRow?['role'] as String? ?? 'technician';
    final elevated = role == 'admin' || role == 'supervisor' || role == 'viewer';
    if (!elevated) {
      query = query.eq('assigned_technician_id', uid);
    }
  }
  final rows = await query.order('updated_at', ascending: false).limit(50);
  return (rows as List<dynamic>)
      .map((e) => _woFromRow(Map<String, dynamic>.from(e as Map)))
      .toList();
});

@Deprecated('sahaElevatorsProvider kullanın')
final localElevatorsPanelProvider = sahaElevatorsProvider;

@Deprecated('sahaWorkOrdersProvider kullanın')
final localWorkOrdersPanelProvider = sahaWorkOrdersProvider;
