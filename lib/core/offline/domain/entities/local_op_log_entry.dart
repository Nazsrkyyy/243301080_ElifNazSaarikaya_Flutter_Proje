/// `local_oplog` satırı — FIFO senkron kuyruğu.
final class LocalOpLogEntry {
  const LocalOpLogEntry({
    required this.id,
    required this.entityTable,
    required this.operation,
    required this.recordId,
    required this.payloadJson,
    required this.createdAtMs,
  });

  final int id;
  final String entityTable;
  final String operation;
  final String recordId;
  final String payloadJson;
  final int createdAtMs;
}
