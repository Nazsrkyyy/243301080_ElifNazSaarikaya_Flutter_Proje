import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_env.dart';
import '../../core/data/konya_sample_seed.dart';
import '../../core/offline/infrastructure/database/offline_database.dart';
import '../../core/offline/infrastructure/repositories/sqflite_local_mirror_repository.dart';

/// Windows / Linux / macOS: `openDatabase` için FFI fabrikası (aksi halde uygulama çöker).
void ensureSqfliteForDesktop() {
  if (kIsWeb) return;
  switch (defaultTargetPlatform) {
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.macOS:
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    default:
      break;
  }
}

Future<void> bootstrapSupabase() async {
  final url = envSupabaseUrl();
  final anonKey = envSupabaseAnonKey();
  if (url.isEmpty || anonKey.isEmpty) {
    return;
  }
  await Supabase.initialize(
    url: url,
    anonKey: anonKey,
  );
  try {
    await ensureKonyaSampleData();
  } catch (e, st) {
    debugPrint('ensureKonyaSampleData: $e\n$st');
  }
}

/// Yerel SQLite + OpLog (internetsiz çalışma).
Future<void> bootstrapLocalData() async {
  await OfflineDatabase.instance.open();
  if (!isSupabaseConfigured) {
    try {
      final repo = SqfliteLocalMirrorRepository(OfflineDatabase.instance);
      await ensureOfflineKonyaSampleData(repo);
    } catch (e, st) {
      debugPrint('ensureOfflineKonyaSampleData: $e\n$st');
    }
  }
}

bool get isSupabaseConfigured => isSupabaseConfiguredEnv;
