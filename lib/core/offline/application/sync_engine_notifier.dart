import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../domain/repositories/local_mirror_repository.dart';
import '../domain/repositories/remote_sync_repository.dart';
import '../infrastructure/providers/offline_providers.dart';
import 'sync_engine_state.dart';

/// FIFO `local_oplog` senkronu + `connectivity_plus` dinleyicisi.
final syncEngineProvider =
    NotifierProvider<SyncEngineNotifier, SyncEngineState>(SyncEngineNotifier.new);

final class SyncEngineNotifier extends Notifier<SyncEngineState> {
  ProviderSubscription<AsyncValue<List<ConnectivityResult>>>? _connSub;

  @override
  SyncEngineState build() {
    _connSub = ref.listen<AsyncValue<List<ConnectivityResult>>>(
      connectivityProvider,
      (prev, next) {
        final list = next.valueOrNull;
        if (list != null && _isOnline(list)) {
          unawaited(flushQueue());
        }
      },
      fireImmediately: true,
    );
    ref.onDispose(() {
      _connSub?.close();
      _connSub = null;
    });
    return SyncEngineState.idle;
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet,
    );
  }

  LocalMirrorRepository get _local => ref.read(localMirrorRepositoryProvider);
  RemoteSyncRepository get _remote => ref.read(remoteSyncRepositoryProvider);

  /// Kuyruğu boşaltır (FIFO). Başarılı girdiler silinir; hata durur.
  Future<void> flushQueue() async {
    if (!isSupabaseConfigured) {
      final n = await _local.pendingOpLogCount();
      state = SyncEngineState(isFlushing: false, pendingOpLogCount: n);
      return;
    }

    state = state.copyWith(isFlushing: true, clearLastError: true);
    try {
      while (true) {
        final batch = await _local.peekOpLogFifo(limit: 1);
        if (batch.isEmpty) break;
        final e = batch.first;
        try {
          await _remote.applyOpLogEntry(e);
          await _local.removeOpLogByIds([e.id]);
        } catch (err) {
          state = state.copyWith(
            isFlushing: false,
            pendingOpLogCount: await _local.pendingOpLogCount(),
            lastError: err.toString(),
          );
          return;
        }
      }
      state = SyncEngineState(
        isFlushing: false,
        pendingOpLogCount: await _local.pendingOpLogCount(),
      );
    } catch (e) {
      state = state.copyWith(
        isFlushing: false,
        pendingOpLogCount: await _local.pendingOpLogCount(),
        lastError: e.toString(),
      );
    }
  }

  /// Bekleyen kayıt sayısını yenile (UI yok; isteğe bağlı çağrı).
  Future<void> refreshPendingCount() async {
    final n = await _local.pendingOpLogCount();
    state = state.copyWith(pendingOpLogCount: n);
  }
}
