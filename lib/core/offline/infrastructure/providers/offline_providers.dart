import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/local_mirror_repository.dart';
import '../../domain/repositories/remote_sync_repository.dart';
import '../database/offline_database.dart';
import '../repositories/sqflite_local_mirror_repository.dart';
import '../repositories/supabase_sync_repository.dart';

/// Yerel SQLite (singleton).
final localDatabaseProvider = Provider<OfflineDatabase>((ref) {
  return OfflineDatabase.instance;
});

final localMirrorRepositoryProvider = Provider<LocalMirrorRepository>((ref) {
  return SqfliteLocalMirrorRepository(ref.watch(localDatabaseProvider));
});

final remoteSyncRepositoryProvider = Provider<RemoteSyncRepository>((ref) {
  return SupabaseSyncRepository();
});

/// Ağ durumu (SyncEngine tarafından dinlenir).
final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});
