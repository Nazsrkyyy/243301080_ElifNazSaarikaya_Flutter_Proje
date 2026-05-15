import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';
import '../domain/maintenance_schedule_models.dart';

Future<List<WorkOrderScheduleItem>> _workOrdersFromLocal(Ref ref) async {
  final repo = ref.read(localMirrorRepositoryProvider);
  final locals = await repo.listWorkOrders();
  final open = locals
      .where((w) => w.status == 'open' || w.status == 'in_progress')
      .toList();
  if (open.isEmpty) return const [];

  final elevators = await repo.listElevators();
  final byId = {for (final e in elevators) e.id: e};
  open.sort((a, b) {
    final ta = a.scheduledAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final tb = b.scheduledAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return ta.compareTo(tb);
  });
  return open
      .map(
        (w) => WorkOrderScheduleItem(
          id: w.id,
          elevatorId: w.elevatorId,
          title: w.title,
          status: w.status,
          priority: w.priority,
          buildingName: byId[w.elevatorId]?.buildingName ?? byId[w.elevatorId]?.uavtCode,
          scheduledAt: w.scheduledAt?.toLocal(),
          description: w.description,
        ),
      )
      .toList();
}

Future<List<WorkOrderScheduleItem>> _workOrdersFromSupabase() async {
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  final dynamic rows;

  if (uid == null) {
    rows = await client
        .from('work_orders')
        .select(
          'id, elevator_id, title, description, status, priority, scheduled_at, '
          'elevators ( building_name )',
        )
        .inFilter('status', ['open', 'in_progress'])
        .order('scheduled_at', ascending: true)
        .limit(80);
  } else {
    final userRow = await client.from('users').select('role').eq('id', uid).maybeSingle();
    final role = userRow?['role'] as String? ?? 'technician';
    final elevated = role == 'admin' || role == 'supervisor' || role == 'viewer';

    if (elevated) {
      rows = await client
          .from('work_orders')
          .select(
            'id, elevator_id, title, description, status, priority, scheduled_at, '
            'elevators ( building_name )',
          )
          .inFilter('status', ['open', 'in_progress'])
          .order('scheduled_at', ascending: true)
          .limit(80);
    } else {
      rows = await client
          .from('work_orders')
          .select(
            'id, elevator_id, title, description, status, priority, scheduled_at, '
            'elevators ( building_name )',
          )
          .or('assigned_technician_id.eq.$uid,created_by.eq.$uid')
          .inFilter('status', ['open', 'in_progress'])
          .order('scheduled_at', ascending: true)
          .limit(80);
    }
  }

  final list = <WorkOrderScheduleItem>[];
  for (final raw in rows as List<dynamic>) {
    final m = Map<String, dynamic>.from(raw as Map);
    final elev = m['elevators'];
    String? building;
    if (elev is Map) {
      building = elev['building_name'] as String?;
    }
    list.add(
      WorkOrderScheduleItem(
        id: '${m['id']}',
        elevatorId: '${m['elevator_id']}',
        title: m['title'] as String? ?? 'İş emri',
        status: m['status'] as String? ?? 'open',
        priority: m['priority'] as String? ?? 'normal',
        buildingName: building,
        scheduledAt: m['scheduled_at'] == null
            ? null
            : DateTime.tryParse(m['scheduled_at'].toString())?.toLocal(),
        description: m['description'] as String?,
      ),
    );
  }
  return list;
}

final myActiveWorkOrdersProvider =
    FutureProvider.autoDispose<List<WorkOrderScheduleItem>>((ref) async {
  if (!isSupabaseConfigured) {
    return _workOrdersFromLocal(ref);
  }
  try {
    return await _workOrdersFromSupabase();
  } catch (_) {
    return _workOrdersFromLocal(ref);
  }
});

final periodicDueElevatorsProvider =
    FutureProvider.autoDispose<List<PeriodicDueItem>>((ref) async {
  if (!isSupabaseConfigured) {
    final els = await ref.read(localMirrorRepositoryProvider).listElevators();
    if (els.isEmpty) return const [];
    final list = els
        .map(
          (e) => PeriodicDueItem(
            elevatorId: e.id,
            buildingName: e.buildingName ?? e.uavtCode ?? 'Asansör',
            status: e.status,
            lastInspectionAt: e.lastPeriodicInspectionAt?.toLocal(),
            nextDueAt: e.nextPeriodicInspectionDueAt?.toLocal(),
            intervalMonths: e.periodicInspectionIntervalMonths,
          ),
        )
        .toList();
    list.sort((a, b) {
      final ta = a.nextDueAt ?? DateTime(2100);
      final tb = b.nextDueAt ?? DateTime(2100);
      return ta.compareTo(tb);
    });
    return list;
  }

  try {
    final client = Supabase.instance.client;
    dynamic rows;
    try {
      rows = await client
          .from('elevators')
          .select(
            'id, building_name, status, last_periodic_inspection_at, '
            'next_periodic_inspection_due_at, periodic_inspection_interval_months',
          )
          .order('next_periodic_inspection_due_at', ascending: true)
          .limit(100);
    } catch (_) {
      rows = await client
          .from('elevators')
          .select('id, building_name, status')
          .order('building_name', ascending: true)
          .limit(100);
    }

    final list = <PeriodicDueItem>[];
    for (final raw in rows as List<dynamic>) {
      final m = Map<String, dynamic>.from(raw as Map);
      list.add(
        PeriodicDueItem(
          elevatorId: '${m['id']}',
          buildingName: (m['building_name'] as String?) ?? 'Asansör',
          status: m['status'] as String? ?? 'operational',
          lastInspectionAt: m['last_periodic_inspection_at'] == null
              ? null
              : DateTime.tryParse(m['last_periodic_inspection_at'].toString())?.toLocal(),
          nextDueAt: m['next_periodic_inspection_due_at'] == null
              ? null
              : DateTime.tryParse(m['next_periodic_inspection_due_at'].toString())?.toLocal(),
          intervalMonths: (m['periodic_inspection_interval_months'] as num?)?.toInt() ?? 12,
        ),
      );
    }
    return list;
  } catch (_) {
    return const [];
  }
});

final recentMaintenanceReportsProvider =
    FutureProvider.autoDispose<List<RecentReportItem>>((ref) async {
  if (!isSupabaseConfigured) {
    final repo = ref.read(localMirrorRepositoryProvider);
    final reports = await repo.listMaintenanceReports();
    if (reports.isEmpty) return const [];
    final elevators = await repo.listElevators();
    final byId = {for (final e in elevators) e.id: e};
    final list = reports
        .map(
          (r) => RecentReportItem(
            id: r.id,
            workOrderId: r.workOrderId,
            elevatorId: r.elevatorId,
            buildingName: byId[r.elevatorId]?.buildingName ??
                byId[r.elevatorId]?.uavtCode ??
                'Asansör',
            submittedAt: r.submittedAt.toLocal(),
          ),
        )
        .toList();
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  try {
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    final dynamic rows;
    if (uid == null) {
      rows = await client
          .from('maintenance_reports')
          .select(
            'id, work_order_id, elevator_id, submitted_at, '
            'elevators ( building_name )',
          )
          .order('submitted_at', ascending: false)
          .limit(30);
    } else {
      rows = await client
          .from('maintenance_reports')
          .select(
            'id, work_order_id, elevator_id, submitted_at, '
            'elevators ( building_name )',
          )
          .eq('technician_id', uid)
          .order('submitted_at', ascending: false)
          .limit(30);
    }

    final list = <RecentReportItem>[];
    for (final raw in rows as List<dynamic>) {
      final m = Map<String, dynamic>.from(raw as Map);
      final elev = m['elevators'];
      var building = 'Asansör';
      if (elev is Map && elev['building_name'] != null) {
        building = elev['building_name'] as String;
      }
      final submitted = DateTime.tryParse(m['submitted_at'].toString());
      if (submitted == null) continue;
      list.add(
        RecentReportItem(
          id: '${m['id']}',
          workOrderId: '${m['work_order_id']}',
          elevatorId: '${m['elevator_id']}',
          buildingName: building,
          submittedAt: submitted.toLocal(),
        ),
      );
    }
    return list;
  } catch (_) {
    return const [];
  }
});
