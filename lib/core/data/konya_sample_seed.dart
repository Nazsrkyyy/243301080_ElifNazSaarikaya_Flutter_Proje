import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/bootstrap/app_bootstrap.dart';
import 'konya_sample_ids.dart';
import 'supabase_elevator_write.dart';

import '../offline/domain/entities/local_elevator_entity.dart';
import '../offline/domain/entities/local_work_order_entity.dart';
import '../offline/domain/entities/mirror_operation.dart';
import '../offline/domain/repositories/local_mirror_repository.dart';

Future<void> ensureOfflineKonyaSampleData(LocalMirrorRepository repo) async {
  final ts = DateTime.now().toUtc().toIso8601String();
  
  // Elevators
  for (final eMap in _elevators(ts)) {
    final e = LocalElevatorEntity(
      id: eMap['id'] as String,
      uavtCode: eMap['uavt_code'] as String?,
      nfcUid: eMap['nfc_uid'] as String?,
      status: eMap['status'] as String,
      buildingName: eMap['building_name'] as String?,
      floorCount: eMap['floor_count'] as int?,
      cabinOccupancyPercentage: (eMap['cabin_occupancy_percentage'] as num).toDouble(),
      cabinOccupancyUpdatedAt: null,
      lastPeriodicInspectionAt: DateTime.tryParse(eMap['last_periodic_inspection_at'].toString()),
      nextPeriodicInspectionDueAt: DateTime.tryParse(eMap['next_periodic_inspection_due_at'].toString()),
      periodicInspectionIntervalMonths: eMap['periodic_inspection_interval_months'] as int,
      createdAt: DateTime.parse(eMap['created_at'].toString()),
      updatedAt: DateTime.parse(eMap['updated_at'].toString()),
    );
    await repo.applyElevatorMirror(MirrorOperation.insert, e);
  }

  // Work Orders
  for (final wMap in _workOrders(ts)) {
    final w = LocalWorkOrderEntity(
      id: wMap['id'] as String,
      elevatorId: wMap['elevator_id'] as String,
      assignedTechnicianId: wMap['assigned_technician_id'] as String?,
      title: wMap['title'] as String,
      description: wMap['description'] as String?,
      priority: wMap['priority'] as String,
      status: wMap['status'] as String,
      scheduledAt: wMap['scheduled_at'] == null ? null : DateTime.tryParse(wMap['scheduled_at'].toString()),
      completedAt: wMap['completed_at'] == null ? null : DateTime.tryParse(wMap['completed_at'].toString()),
      createdBy: wMap['created_by'] as String?,
      createdAt: DateTime.parse(wMap['created_at'].toString()),
      updatedAt: DateTime.parse(wMap['updated_at'].toString()),
    );
    await repo.applyWorkOrderMirror(MirrorOperation.insert, w);
  }
}

/// Konya 15'li örnek veri — giriş olmadan da listelenir.
Future<void> ensureKonyaSampleData() async {
  if (!isSupabaseConfigured) return;

  final client = Supabase.instance.client;
  final ts = DateTime.now().toUtc().toIso8601String();

  try {
    await upsertElevatorsResilient(client, _elevators(ts));
  } catch (e, st) {
    debugPrint('elevators seed: $e\n$st');
  }

  try {
    await client.from('work_orders').upsert(_workOrders(ts), onConflict: 'id');
  } catch (e) {
    debugPrint('work_orders (full): $e');
    try {
      await client.from('work_orders').upsert(_workOrdersNoUser(ts), onConflict: 'id');
    } catch (e2, st) {
      debugPrint('work_orders seed: $e2\n$st');
    }
  }

  try {
    await client.from('predictive_alerts').upsert(_alerts(ts), onConflict: 'id');
  } catch (e, st) {
    debugPrint('alerts seed: $e\n$st');
  }

  try {
    await client.from('iot_telemetry_logs').upsert(_telemetry(ts), onConflict: 'id');
  } catch (e, st) {
    debugPrint('telemetry seed: $e\n$st');
  }

  try {
    await client.from('maintenance_reports').upsert(_reports(ts), onConflict: 'id');
  } catch (e) {
    debugPrint('reports seed: $e');
  }
}

List<Map<String, dynamic>> _workOrdersNoUser(String ts) {
  return _workOrders(ts)
      .map(
        (r) => Map<String, dynamic>.from(r)
          ..['assigned_technician_id'] = null
          ..['created_by'] = null,
      )
      .toList();
}

List<Map<String, dynamic>> _elevators(String ts) {
  final data = <List<dynamic>>[
    ['UAVT-42-001', 'NFC-KNY-01', 'operational', 'Selçuklu Plaza A Blok', 15, 20, '2026-01-10', '2027-01-10'],
    ['UAVT-42-002', 'NFC-KNY-02', 'maintenance', 'Selçuklu Plaza B Blok', 15, 0, '2025-05-15', '2026-05-15'],
    ['UAVT-42-003', 'NFC-KNY-03', 'operational', 'Meram Konutları C1', 8, 45, '2026-03-20', '2027-03-20'],
    ['UAVT-42-004', 'NFC-KNY-04', 'out_of_service', 'Meram Konutları C2', 8, 0, '2025-04-10', '2026-04-10'],
    ['UAVT-42-005', 'NFC-KNY-05', 'operational', 'Karatay İş Merkezi', 12, 80, '2026-02-05', '2027-02-05'],
    ['UAVT-42-006', 'NFC-KNY-06', 'operational', 'Mevlana Hastanesi Ana Bina', 6, 10, '2026-04-01', '2027-04-01'],
    ['UAVT-42-007', 'NFC-KNY-07', 'maintenance', 'Mevlana Hastanesi Ek Bina', 4, 0, '2025-05-20', '2026-05-20'],
    ['UAVT-42-008', 'NFC-KNY-08', 'operational', 'Teknokent İdari Bina', 5, 30, '2026-01-25', '2027-01-25'],
    ['UAVT-42-009', 'NFC-KNY-09', 'operational', 'Bosna Hersek Öğrenci Yurdu', 10, 95, '2025-09-10', '2026-09-10'],
    ['UAVT-42-010', 'NFC-KNY-10', 'operational', 'Bosna Hersek Öğrenci Yurdu B', 10, 60, '2025-09-10', '2026-09-10'],
    ['UAVT-42-011', 'NFC-KNY-11', 'out_of_service', 'Erenköy Sitesi A Blok', 7, 0, '2024-12-01', '2025-12-01'],
    ['UAVT-42-012', 'NFC-KNY-12', 'operational', 'Nalçacı Avm Yük Asansörü', 3, 15, '2026-05-01', '2027-05-01'],
    ['UAVT-42-013', 'NFC-KNY-13', 'operational', 'Nalçacı Avm Müşteri 1', 4, 100, '2026-05-01', '2027-05-01'],
    ['UAVT-42-014', 'NFC-KNY-14', 'maintenance', 'Nalçacı Avm Müşteri 2', 4, 0, '2025-05-22', '2026-05-22'],
    ['UAVT-42-015', 'NFC-KNY-15', 'operational', 'Zafer Sanayi İdari Bina', 3, 0, '2026-02-14', '2027-02-14'],
  ];
  return [
    for (var i = 0; i < data.length; i++)
      {
        'id': KonyaSampleIds.elevator(i + 1),
        'uavt_code': data[i][0],
        'nfc_uid': data[i][1],
        'status': data[i][2],
        'building_name': data[i][3],
        'floor_count': data[i][4],
        'cabin_occupancy_percentage': data[i][5],
        'last_periodic_inspection_at': '${data[i][6]}T12:00:00Z',
        'next_periodic_inspection_due_at': '${data[i][7]}T12:00:00Z',
        'periodic_inspection_interval_months': 12,
        'created_at': ts,
        'updated_at': ts,
      },
  ];
}

List<Map<String, dynamic>> _workOrders(String ts) {
  final rows = <List<dynamic>>[
    [1, 3, 1, 'Aylık Periyodik Bakım', 'Genel yağlama ve kabin içi kontrol', 'normal', 'completed', '2026-05-01', '2026-05-01 14:30:00'],
    [2, 4, 2, 'Kapı Sensör Arızası', 'Zemin kat kapı sensörü kapanmıyor', 'high', 'completed', '2026-05-22', '2026-05-22 10:00:00'],
    [3, 5, 1, 'Kabin İçi Aydınlatma', 'LED değişimi', 'low', 'completed', '2026-05-10', '2026-05-11 09:15:00'],
    [4, 6, 2, 'Motor Titreme Sorunu', 'Aşırı vibrasyon', 'critical', 'completed', '2026-05-23', '2026-05-23 11:30:00'],
    [5, 7, 1, 'Fren Balatası Kontrolü', 'Sesli çalışma', 'high', 'completed', '2026-05-15', '2026-05-15 11:00:00'],
    [6, 8, 2, 'Aylık Periyodik Bakım', 'Hastane rutin', 'normal', 'completed', '2026-05-02', '2026-05-02 16:20:00'],
    [7, 9, 1, 'Halat Gerginliği Testi', 'IoT uyarısı', 'high', 'in_progress', '2026-05-22', null],
    [8, 10, 2, 'Butonyer Arızası', '4. kat butonu', 'low', 'open', '2026-05-18', null],
    [9, 11, 1, 'Aşırı Yük Sensör Ayarı', 'Yanlış alarm', 'normal', 'open', '2026-05-19', null],
    [10, 12, 2, 'Kuyu Dibi Temizliği', 'Su birikintisi', 'high', 'in_progress', '2026-05-20', null],
    [11, 3, 1, 'Revizyon Panosu', 'Pano değişimi', 'critical', 'open', '2026-05-24', null],
    [12, 4, 2, 'Paraşüt Fren Testi', 'Güvenlik testi', 'critical', 'completed', '2026-05-12', '2026-05-12 17:00:00'],
    [13, 5, 1, 'Aylık Periyodik Bakım', 'AVM rutin', 'normal', 'completed', '2026-05-15', '2026-05-15 08:30:00'],
    [14, 6, 2, 'İnverter Arızası', 'Sürücü yandı', 'critical', 'in_progress', '2026-05-22', null],
    [15, 7, 1, 'Fan Motoru Değişimi', 'Havalandırma', 'low', 'open', '2026-05-17', null],
  ];
  return [
    for (final r in rows)
      {
        'id': KonyaSampleIds.workOrder(r[0] as int),
        'elevator_id': KonyaSampleIds.elevator(r[0] as int),
        'assigned_technician_id': KonyaSampleIds.user(r[1] as int),
        'created_by': KonyaSampleIds.user(r[2] as int),
        'title': r[3],
        'description': r[4],
        'priority': r[5],
        'status': r[6],
        'scheduled_at': r[7] == null ? null : '${r[7]}T08:00:00Z',
        'completed_at': r[8] == null ? null : '${r[8]}Z',
        'created_at': ts,
        'updated_at': ts,
      },
  ];
}

List<Map<String, dynamic>> _reports(String ts) {
  final forms = <Map<String, dynamic>>[
    {'oil_check': true, 'door_check': true},
    {'sensor_fix': true},
    {'light_check': true, 'voltage': '24V'},
    {'motor_check': true},
    {'brake_pad_mm': 6, 'noise_test': 'pass'},
    {'general_maintenance': true},
    {'rope_tension': 'ok'},
    {'button_panel_ok': true},
    {'load_cell_calibration': '800kg'},
    {'pit_clean': true},
    {'panel_replaced': true},
    {'parachute_test': 'successful'},
    {'general_maintenance': true},
    {'inverter_replaced': true},
    {'fan_status': 'replaced'},
  ];
  final notes = [
    'Raylar yağlandı.',
    'Kapı sensörü onarıldı.',
    'LED yenilendi.',
    'Motor takozları sıkıldı.',
    'Fren temizlendi.',
    'Hastane rutin tamam.',
    'Halatlar OK.',
    'Buton temizlendi.',
    'Kalibrasyon yapıldı.',
    'Su tahliye edildi.',
    'Pano test edildi.',
    'Fren test OK.',
    'AVM sorunsuz.',
    'İnverter değişti.',
    'Fan takıldı.',
  ];
  final techs = [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 3, 4, 5, 6, 7];
  final submitted = [
    '2026-05-01 14:35:00',
    '2026-05-22 10:05:00',
    '2026-05-11 09:20:00',
    '2026-05-23 11:35:00',
    '2026-05-15 11:10:00',
    '2026-05-02 16:25:00',
    '2026-05-22 14:10:00',
    '2026-05-18 10:15:00',
    '2026-05-19 15:50:00',
    '2026-05-20 13:40:00',
    '2026-05-24 16:10:00',
    '2026-05-12 17:10:00',
    '2026-05-15 08:40:00',
    '2026-05-22 09:40:00',
    '2026-05-17 12:55:00',
  ];
  return [
    for (var i = 0; i < 15; i++)
      {
        'id': KonyaSampleIds.report(i + 1),
        'work_order_id': KonyaSampleIds.workOrder(i + 1),
        'elevator_id': KonyaSampleIds.elevator(i + 1),
        'technician_id': KonyaSampleIds.user(techs[i]),
        'ts_en_13015_form': forms[i],
        'biometric_signature_hash': 'sign_hash_${87123 + i}',
        'notes': notes[i],
        'submitted_at': '${submitted[i].replaceFirst(' ', 'T')}Z',
        'created_at': ts,
        'updated_at': ts,
      },
  ];
}

List<Map<String, dynamic>> _alerts(String ts) {
  final rows = <List<dynamic>>[
    [1, 1, 'Motor Sürücüsü', 85, 3, true, '2026-05-20'],
    [2, null, 'Halat Yıpranması', 92, 1, false, null],
    [3, 2, 'Kapı Motoru', 75, 7, true, '2026-05-21'],
    [4, null, 'Kabin Butonyeri', 60, 15, false, null],
    [5, 1, 'Fren Bobini', 40, 30, true, '2026-05-18'],
    [6, null, 'Patlayıcı Valf', 88, 2, false, null],
    [7, 2, 'Aşırı Yük Sensörü', 65, 10, true, '2026-05-19'],
    [8, null, 'Paraşüt Fren', 55, 20, false, null],
    [9, 1, 'Kabin İçi Fan', 95, 0, true, '2026-05-22'],
    [10, null, 'Fotosel Sensör', 70, 8, false, null],
    [11, 2, 'Akü Grubu', 80, 5, true, '2026-05-17'],
    [12, null, 'Kontaktörler', 60, 14, false, null],
    [13, 1, 'Kabin Patenleri', 50, 25, true, '2026-05-16'],
    [14, null, 'Ana Anakart', 45, 35, false, null],
    [15, 2, 'Gösterge Paneli', 90, 2, true, '2026-05-22'],
  ];
  return [
    for (final r in rows)
      {
        'id': KonyaSampleIds.alert(r[0] as int),
        'elevator_id': KonyaSampleIds.elevator(r[0] as int),
        'acknowledged_by': r[1] == null ? null : KonyaSampleIds.user(r[1] as int),
        'predicted_component': r[2],
        'failure_probability_percentage': r[3],
        'estimated_failure_days': r[4],
        'acknowledged': r[5],
        'acknowledged_at': r[6] == null ? null : '${r[6]}T12:00:00Z',
        'created_at': ts,
        'updated_at': ts,
      },
  ];
}

List<Map<String, dynamic>> _telemetry(String ts) {
  final rows = <List<dynamic>>[
    [4.5, 22.1, 45.2, 30.5, '2026-05-22 10:00:00'],
    [4.8, 23.5, 46.8, 31.0, '2026-05-22 10:05:00'],
    [2.1, 15.0, 35.0, 40.2, '2026-05-22 10:10:00'],
    [2.3, 16.2, 35.5, 40.1, '2026-05-22 10:15:00'],
    [1.2, 12.5, 28.4, 45.0, '2026-05-22 10:20:00'],
    [1.1, 12.3, 28.5, 45.1, '2026-05-22 10:25:00'],
    [5.5, 25.0, 50.1, 25.0, '2026-05-22 10:30:00'],
    [5.8, 26.1, 51.0, 24.5, '2026-05-22 10:35:00'],
    [3.0, 18.0, 38.0, 35.0, '2026-05-22 10:40:00'],
    [3.2, 18.5, 38.5, 35.5, '2026-05-22 10:45:00'],
    [1.5, 14.0, 30.0, 42.0, '2026-05-22 10:50:00'],
    [1.4, 13.8, 29.8, 42.1, '2026-05-22 10:55:00'],
    [1.8, 16.0, 32.5, 38.0, '2026-05-22 11:00:00'],
    [1.9, 16.5, 33.0, 37.5, '2026-05-22 11:05:00'],
    [1.3, 13.0, 29.0, 44.0, '2026-05-22 11:10:00'],
  ];
  return [
    for (var i = 0; i < rows.length; i++)
      {
        'id': KonyaSampleIds.telemetry(i + 1),
        'elevator_id': KonyaSampleIds.elevator(i + 1),
        'vibration_level': rows[i][0],
        'motor_current': rows[i][1],
        'temperature': rows[i][2],
        'humidity': rows[i][3],
        'recorded_at': '${(rows[i][4] as String).replaceFirst(' ', 'T')}Z',
        'created_at': ts,
      },
  ];
}
