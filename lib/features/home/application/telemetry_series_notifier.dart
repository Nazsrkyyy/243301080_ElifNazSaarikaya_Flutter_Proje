import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';

List<double> _fallbackSeries() {
  return List.generate(20, (i) {
    final t = i / 3;
    return 0.28 + 0.06 * math.sin(t) + 0.004 * i;
  });
}

/// Supabase Realtime (iot_telemetry_logs INSERT) + yerel önbellek birleşimi.
final vibrationSeriesProvider =
    NotifierProvider<VibrationSeriesNotifier, List<double>>(VibrationSeriesNotifier.new);

class VibrationSeriesNotifier extends Notifier<List<double>> {
  RealtimeChannel? _channel;

  @override
  List<double> build() {
    ref.onDispose(() {
      final ch = _channel;
      _channel = null;
      if (ch != null) {
        unawaited(ch.unsubscribe());
      }
    });
    Future.microtask(_bootstrap);
    return _fallbackSeries();
  }

  Future<void> _bootstrap() async {
    final mirror = ref.read(localMirrorRepositoryProvider);
    final local = await mirror.recentVibrationSeries();
    if (local.isNotEmpty) {
      state = local;
    }
    if (!isSupabaseConfigured) return;

    final client = Supabase.instance.client;
    _channel = client.channel('iot_public_${DateTime.now().millisecondsSinceEpoch}');
    _channel!.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'iot_telemetry_logs',
      callback: (payload) async {
        final row = payload.newRecord;
        final v = row['vibration_level'];
        if (v == null) return;
        final vib = (v as num).toDouble();
        final elev = row['elevator_id']?.toString();
        final mc = row['motor_current'];
        final temp = row['temperature'];
        await mirror.appendTelemetrySample(
          elevatorId: elev,
          vibration: vib,
          motorCurrent: mc == null ? null : (mc as num).toDouble(),
          temperature: temp == null ? null : (temp as num).toDouble(),
        );
        final next = await mirror.recentVibrationSeries();
        state = next.isEmpty ? _fallbackSeries() : next;
      },
    );
    _channel!.subscribe();
  }
}
