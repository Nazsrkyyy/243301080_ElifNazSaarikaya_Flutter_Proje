import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_env.dart';
import '../../core/data/supabase_auth_bootstrap.dart';
import '../../core/data/supabase_demo_seed.dart';
import '../../core/offline/infrastructure/database/offline_database.dart';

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
  await ensureTechnicianSession();
  try {
    await ensureSupabaseDemoData();
  } catch (e, st) {
    debugPrint('ensureSupabaseDemoData: $e\n$st');
  }
}

/// Yerel SQLite + OpLog (internetsiz çalışma).
Future<void> bootstrapLocalData() async {
  await OfflineDatabase.instance.open();
}

bool get isSupabaseConfigured => isSupabaseConfiguredEnv;
