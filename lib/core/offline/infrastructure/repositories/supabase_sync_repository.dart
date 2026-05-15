import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/local_op_log_entry.dart';
import '../../domain/repositories/remote_sync_repository.dart';

/// Supabase’e `local_oplog` girdisini uygular (Infrastructure).
final class SupabaseSyncRepository implements RemoteSyncRepository {
  SupabaseSyncRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<void> applyOpLogEntry(LocalOpLogEntry entry) async {
    if (entry.entityTable == '_rpc') {
      final map = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
      final fn = map['function'] as String;
      final raw = map['params'];
      final params = raw is Map
          ? Map<String, dynamic>.from(Map<Object?, Object?>.from(raw))
          : <String, dynamic>{};
      await _client.rpc(fn, params: params);
      return;
    }

    final table = entry.entityTable;
    final payload = jsonDecode(entry.payloadJson) as Map<String, dynamic>;

    switch (entry.operation) {
      case 'insert':
        await _client.from(table).insert(payload);
        return;
      case 'update':
        final body = Map<String, dynamic>.from(payload)..remove('id');
        await _client.from(table).update(body).eq('id', entry.recordId);
        return;
      case 'delete':
        await _client.from(table).delete().eq('id', entry.recordId);
        return;
      default:
        throw UnsupportedError('Bilinmeyen işlem: ${entry.operation}');
    }
  }
}
