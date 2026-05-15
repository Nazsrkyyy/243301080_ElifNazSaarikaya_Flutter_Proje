import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite: ayna tabloları + `local_oplog` + telemetri + bakım taslağı.
final class OfflineDatabase {
  OfflineDatabase._();

  static final OfflineDatabase instance = OfflineDatabase._();

  Database? _db;

  Database get db {
    final d = _db;
    if (d == null) {
      throw StateError('OfflineDatabase.open() çağrılmadı');
    }
    return d;
  }

  static const _dbVersion = 3;

  Future<void> open() async {
    if (_db != null) return;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'elevator_maintenance.db');
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createV2(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('DROP TABLE IF EXISTS op_log');
      await _createV2(db);
    }
    if (oldVersion < 3) {
      await _ensureElevatorScheduleColumns(db);
    }
  }

  /// v2 tablolarında eksik periyodik sütunları idempotent ekler.
  Future<void> _ensureElevatorScheduleColumns(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(local_elevators)');
    final names = cols.map((c) => c['name'] as String).toSet();
    if (!names.contains('last_periodic_inspection_at')) {
      await db.execute(
        'ALTER TABLE local_elevators ADD COLUMN last_periodic_inspection_at TEXT;',
      );
    }
    if (!names.contains('next_periodic_inspection_due_at')) {
      await db.execute(
        'ALTER TABLE local_elevators ADD COLUMN next_periodic_inspection_due_at TEXT;',
      );
    }
    if (!names.contains('periodic_inspection_interval_months')) {
      await db.execute(
        'ALTER TABLE local_elevators ADD COLUMN periodic_inspection_interval_months INTEGER NOT NULL DEFAULT 12;',
      );
    }
  }

  Future<void> _createV2(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS local_elevators (
  id TEXT PRIMARY KEY,
  uavt_code TEXT,
  nfc_uid TEXT,
  status TEXT NOT NULL,
  building_name TEXT,
  floor_count INTEGER,
  cabin_occupancy_percentage REAL NOT NULL DEFAULT 0,
  cabin_occupancy_updated_at TEXT,
  last_periodic_inspection_at TEXT,
  next_periodic_inspection_due_at TEXT,
  periodic_inspection_interval_months INTEGER NOT NULL DEFAULT 12,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS local_work_orders (
  id TEXT PRIMARY KEY,
  elevator_id TEXT NOT NULL,
  assigned_technician_id TEXT,
  title TEXT NOT NULL,
  description TEXT,
  priority TEXT NOT NULL,
  status TEXT NOT NULL,
  scheduled_at TEXT,
  completed_at TEXT,
  created_by TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS local_maintenance_reports (
  id TEXT PRIMARY KEY,
  work_order_id TEXT NOT NULL,
  elevator_id TEXT NOT NULL,
  technician_id TEXT NOT NULL,
  ts_en_13015_form TEXT NOT NULL,
  biometric_signature_provider TEXT,
  biometric_signature_reference TEXT,
  biometric_signature_hash TEXT,
  biometric_signed_at TEXT,
  notes TEXT,
  submitted_at TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS local_oplog (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entity_table TEXT NOT NULL,
  operation TEXT NOT NULL,
  record_id TEXT NOT NULL,
  payload TEXT NOT NULL,
  created_at_ms INTEGER NOT NULL
);
''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_oplog_fifo ON local_oplog(id ASC);',
    );
    await db.execute('''
CREATE TABLE IF NOT EXISTS maintenance_draft (
  id TEXT PRIMARY KEY,
  elevator_id TEXT,
  work_order_id TEXT,
  form_json TEXT NOT NULL,
  signature_strokes TEXT,
  updated_at INTEGER NOT NULL
);
''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS telemetry_points (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  elevator_id TEXT,
  vibration REAL,
  motor_current REAL,
  temperature REAL,
  recorded_at INTEGER NOT NULL
);
''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_telemetry_time ON telemetry_points(recorded_at);',
    );
  }

  Future<T> runInTransaction<T>(
    Future<T> Function(Transaction txn) action,
  ) {
    return db.transaction(action);
  }

  Future<void> insertOpLog({
    required String entityTable,
    required String operation,
    required String recordId,
    required String payloadJson,
  }) async {
    await db.insert('local_oplog', {
      'entity_table': entityTable,
      'operation': operation,
      'record_id': recordId,
      'payload': payloadJson,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, Object?>>> rawOpLogFifo({int limit = 100}) async {
    return db.query(
      'local_oplog',
      orderBy: 'id ASC',
      limit: limit,
    );
  }

  Future<void> deleteOpLogIds(List<int> ids) async {
    if (ids.isEmpty) return;
    final batch = db.batch();
    for (final id in ids) {
      batch.delete('local_oplog', where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  Future<int> countOpLog() async {
    final n = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM local_oplog'),
    );
    return n ?? 0;
  }

  Future<void> upsertMaintenanceDraft({
    required String id,
    String? elevatorId,
    String? workOrderId,
    required Map<String, Object?> formJson,
    List<Map<String, dynamic>>? signatureStrokes,
  }) async {
    await db.insert(
      'maintenance_draft',
      {
        'id': id,
        'elevator_id': elevatorId,
        'work_order_id': workOrderId,
        'form_json': jsonEncode(formJson),
        'signature_strokes': signatureStrokes == null
            ? null
            : jsonEncode(signatureStrokes),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getMaintenanceDraft(String id) async {
    final rows = await db.query(
      'maintenance_draft',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return {
      'form_json': jsonDecode(r['form_json']! as String) as Map<String, Object?>,
      'signature_strokes': r['signature_strokes'] == null
          ? null
          : jsonDecode(r['signature_strokes']! as String),
      'elevator_id': r['elevator_id'],
      'work_order_id': r['work_order_id'],
    };
  }

  Future<void> appendTelemetrySample({
    String? elevatorId,
    required double vibration,
    double? motorCurrent,
    double? temperature,
  }) async {
    await db.insert('telemetry_points', {
      'elevator_id': elevatorId,
      'vibration': vibration,
      'motor_current': motorCurrent,
      'temperature': temperature,
      'recorded_at': DateTime.now().millisecondsSinceEpoch,
    });
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM telemetry_points'),
        ) ??
        0;
    if (count > 500) {
      final excess = count - 500;
      await db.rawDelete(
        'DELETE FROM telemetry_points WHERE id IN '
        '(SELECT id FROM telemetry_points ORDER BY recorded_at ASC LIMIT ?)',
        [excess],
      );
    }
  }

  Future<List<double>> recentVibrationSeries({int maxPoints = 40}) async {
    final rows = await db.rawQuery(
      'SELECT vibration FROM telemetry_points WHERE vibration IS NOT NULL '
      'ORDER BY recorded_at DESC LIMIT ?',
      [maxPoints],
    );
    return rows
        .map((e) => (e['vibration'] as num?)?.toDouble())
        .whereType<double>()
        .toList()
        .reversed
        .toList();
  }
}
