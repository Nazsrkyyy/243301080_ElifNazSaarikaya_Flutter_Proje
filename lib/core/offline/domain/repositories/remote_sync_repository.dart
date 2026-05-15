import '../entities/local_op_log_entry.dart';

/// `local_oplog` girdisini Supabase’e uygular.
abstract class RemoteSyncRepository {
  Future<void> applyOpLogEntry(LocalOpLogEntry entry);
}
