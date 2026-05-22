import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_auth_bootstrap.dart';
import 'supabase_elevator_write.dart';

/// Doğrudan Supabase CRUD (anon key + saha RLS; kuyruk yok).
final class SupabaseFieldService {
  SupabaseFieldService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> insertMaintenanceReport(Map<String, dynamic> row) async {
    await ensureTechnicianSession();
    final uid = resolveTechnicianId();
    if (uid == null) {
      throw StateError(
        'Teknisyen kimliği yok. .env içine SAHA_TECH_EMAIL/SAHA_TECH_PASSWORD '
        'veya SAHA_TECHNICIAN_ID ekleyin; ya da Supabase’de Anonymous sign-ins açın.',
      );
    }
    final payload = Map<String, dynamic>.from(row);
    payload['technician_id'] = uid;
    await _client.from('maintenance_reports').insert(payload);
  }

  Future<void> insertElevator(Map<String, dynamic> row) async {
    await insertElevatorResilient(_client, row);
  }

  Future<void> insertWorkOrder(Map<String, dynamic> row) async {
    await ensureTechnicianSession();
    final uid = currentTechnicianId();
    final payload = Map<String, dynamic>.from(row);
    if (uid != null) {
      payload['assigned_technician_id'] ??= uid;
      payload['created_by'] ??= uid;
    }
    await _client.from('work_orders').insert(payload);
  }

  Future<void> updateElevatorNfc(String elevatorId, String nfcUid) async {
    await _client.from('elevators').update({
      'nfc_uid': nfcUid.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', elevatorId);
  }
}

String formatSupabaseError(Object e) {
  if (e is PostgrestException) {
    final msg = e.message;
    if (msg.isNotEmpty) return msg;
    return e.code ?? 'postgrest';
  }
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid') || m.contains('credentials')) {
      return 'Geçersiz e-posta veya şifre';
    }
    return e.message;
  }
  return e.toString();
}
