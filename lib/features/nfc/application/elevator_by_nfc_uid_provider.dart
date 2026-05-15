import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/offline/domain/entities/local_elevator_entity.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';
import '../domain/elevator_nfc_match.dart';

ElevatorNfcMatch _matchFromLocal(LocalElevatorEntity e) {
  return ElevatorNfcMatch(
    id: e.id,
    buildingName: e.buildingName ?? e.uavtCode ?? 'Asansör',
    status: e.status,
    nfcUid: e.nfcUid,
    uavtCode: e.uavtCode,
  );
}

bool _nfcEquals(String a, String b) {
  final x = a.trim();
  final y = b.trim();
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  if (x.toUpperCase() == y.toUpperCase()) return true;
  final compactX = x.replaceAll(':', '').toUpperCase();
  final compactY = y.replaceAll(':', '').toUpperCase();
  return compactX == compactY;
}

Future<ElevatorNfcMatch?> _lookupLocal(Ref ref, String trimmed) async {
  final list = await ref.read(localMirrorRepositoryProvider).listElevators();
  for (final e in list) {
    final uid = e.nfcUid;
    if (uid != null && _nfcEquals(uid, trimmed)) {
      return _matchFromLocal(e);
    }
  }
  return null;
}

Future<ElevatorNfcMatch?> _lookupSupabase(String trimmed) async {
  if (!isSupabaseConfigured) return null;

  final client = Supabase.instance.client;
  final row = await client
      .from('elevators')
      .select('id, building_name, status, nfc_uid, uavt_code')
      .eq('nfc_uid', trimmed)
      .maybeSingle();

  if (row != null) {
    final m = Map<String, dynamic>.from(row);
    return ElevatorNfcMatch(
      id: '${m['id']}',
      buildingName: (m['building_name'] as String?) ?? 'Asansör',
      status: '${m['status'] ?? 'unknown'}',
      nfcUid: m['nfc_uid'] as String?,
      uavtCode: m['uavt_code'] as String?,
    );
  }

  final rowHex = await client
      .from('elevators')
      .select('id, building_name, status, nfc_uid, uavt_code')
      .eq('nfc_uid', _colonSeparatedHex(trimmed))
      .maybeSingle();

  if (rowHex != null) {
    final m = Map<String, dynamic>.from(rowHex);
    return ElevatorNfcMatch(
      id: '${m['id']}',
      buildingName: (m['building_name'] as String?) ?? 'Asansör',
      status: '${m['status'] ?? 'unknown'}',
      nfcUid: m['nfc_uid'] as String?,
      uavtCode: m['uavt_code'] as String?,
    );
  }

  return null;
}

/// Yerel SQLite + Supabase `elevators.nfc_uid` ile eşleşme.
final elevatorByNfcUidProvider =
    FutureProvider.autoDispose.family<ElevatorNfcMatch?, String>((ref, nfcUid) async {
  final trimmed = nfcUid.trim();
  if (trimmed.isEmpty) return null;

  final local = await _lookupLocal(ref, trimmed);
  if (local != null) return local;

  try {
    return await _lookupSupabase(trimmed);
  } catch (_) {
    return null;
  }
});

String _colonSeparatedHex(String compactHex) {
  if (compactHex.length % 2 != 0 || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(compactHex)) {
    return compactHex;
  }
  final buf = StringBuffer();
  for (var i = 0; i < compactHex.length; i += 2) {
    if (i > 0) buf.write(':');
    buf.write(compactHex.substring(i, i + 2).toUpperCase());
  }
  return buf.toString();
}
