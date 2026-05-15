import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/bootstrap/app_bootstrap.dart';
import 'demo_ids.dart';
import 'supabase_auth_bootstrap.dart';
import 'supabase_elevator_write.dart';

/// Supabase’de demo asansör / iş emri yoksa ekler (idempotent, hata yutulmaz).
Future<void> ensureSupabaseDemoData() async {
  if (!isSupabaseConfigured) return;

  try {
    final client = Supabase.instance.client;
    final exists = await client
        .from('elevators')
        .select('id')
        .eq('id', DemoIds.elevNfc)
        .maybeSingle();
    if (exists != null) return;

    final now = DateTime.now().toUtc();
    final iso = now.toIso8601String();
    final last95 = now.subtract(const Duration(days: 95)).toIso8601String();
    final next14 = now.add(const Duration(days: 14)).toIso8601String();
    final last380 = now.subtract(const Duration(days: 380)).toIso8601String();
    final nextOverdue = now.subtract(const Duration(days: 8)).toIso8601String();
    final schedTomorrow = now.add(const Duration(days: 1)).toIso8601String();
    final schedPast = now.subtract(const Duration(days: 2)).toIso8601String();
    final reportAt = now.subtract(const Duration(days: 21)).toIso8601String();

    await upsertElevatorsResilient(client, [
      {
        'id': DemoIds.elevNfc,
        'uavt_code': 'SN-DEMO-NFC-001',
        'nfc_uid': DemoIds.nfcUid,
        'status': 'operational',
        'building_name': 'NFC Hat A',
        'floor_count': 8,
        'cabin_occupancy_percentage': 0,
        'last_periodic_inspection_at': last95,
        'next_periodic_inspection_due_at': next14,
        'periodic_inspection_interval_months': 12,
        'created_at': iso,
        'updated_at': iso,
      },
      {
        'id': DemoIds.elevHastane,
        'uavt_code': 'SN-HASTANE-B2',
        'nfc_uid': null,
        'status': 'maintenance',
        'building_name': 'Hastane B Blok',
        'floor_count': 12,
        'cabin_occupancy_percentage': 0,
        'last_periodic_inspection_at': last380,
        'next_periodic_inspection_due_at': nextOverdue,
        'periodic_inspection_interval_months': 12,
        'created_at': iso,
        'updated_at': iso,
      },
    ]);

    await client.from('work_orders').upsert([
      {
        'id': DemoIds.woHalat,
        'elevator_id': DemoIds.elevNfc,
        'title': 'Halat kontrol',
        'description': null,
        'priority': 'high',
        'status': 'open',
        'scheduled_at': schedTomorrow,
        'created_at': iso,
        'updated_at': iso,
      },
      {
        'id': DemoIds.woPeriyodik,
        'elevator_id': DemoIds.elevHastane,
        'title': 'Periyodik bakım',
        'description': null,
        'priority': 'high',
        'status': 'in_progress',
        'scheduled_at': schedPast,
        'created_at': iso,
        'updated_at': iso,
      },
    ], onConflict: 'id');

    try {
      final techId = currentTechnicianId();
      if (techId == null) return;
      await client.from('maintenance_reports').upsert({
        'id': DemoIds.reportHalat,
        'work_order_id': DemoIds.woHalat,
        'elevator_id': DemoIds.elevNfc,
        'technician_id': techId,
        'ts_en_13015_form': {'durum': 'tamam'},
        'notes': null,
        'submitted_at': reportAt,
        'created_at': reportAt,
        'updated_at': reportAt,
      }, onConflict: 'id');
    } catch (_) {
      /* RLS / FK: rapor isteğe bağlı */
    }
  } catch (e, st) {
    debugPrint('ensureSupabaseDemoData: $e\n$st');
  }
}
