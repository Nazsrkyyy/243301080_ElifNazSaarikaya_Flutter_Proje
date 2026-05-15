import 'package:supabase_flutter/supabase_flutter.dart';

const _periodicKeys = {
  'last_periodic_inspection_at',
  'next_periodic_inspection_due_at',
  'periodic_inspection_interval_months',
};

bool _isMissingColumnError(Object e) {
  final msg = e.toString();
  return msg.contains('PGRST204') ||
      msg.contains('last_periodic_inspection') ||
      msg.contains('schema cache');
}

Map<String, dynamic> stripPeriodicColumns(Map<String, dynamic> row) {
  return Map<String, dynamic>.from(row)
    ..removeWhere((k, _) => _periodicKeys.contains(k));
}

/// `elevators` insert/upsert — periyodik sütunlar yoksa temel şemayla yeniden dener.
Future<void> upsertElevatorsResilient(
  SupabaseClient client,
  List<Map<String, dynamic>> rows, {
  String onConflict = 'id',
}) async {
  try {
    await client.from('elevators').upsert(rows, onConflict: onConflict);
  } catch (e) {
    if (!_isMissingColumnError(e)) rethrow;
    await client.from('elevators').upsert(
          rows.map(stripPeriodicColumns).toList(),
          onConflict: onConflict,
        );
  }
}

Future<void> insertElevatorResilient(
  SupabaseClient client,
  Map<String, dynamic> row,
) async {
  try {
    await client.from('elevators').insert(row);
  } catch (e) {
    if (!_isMissingColumnError(e)) rethrow;
    await client.from('elevators').insert(stripPeriodicColumns(row));
  }
}
