import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/offline/application/sync_engine_notifier.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';
import '../domain/predictive_alert_ui.dart';

final predictiveAlertsProvider =
    FutureProvider.autoDispose<List<PredictiveAlertUi>>((ref) async {
  if (!isSupabaseConfigured) {
    return const [
      PredictiveAlertUi(
        id: 'demo-1',
        elevatorId: 'demo-elevator',
        component: 'Halat / süspansiyon',
        failureProbability: 78,
        estimatedFailureDays: 45,
        acknowledged: false,
      ),
      PredictiveAlertUi(
        id: 'demo-2',
        elevatorId: 'demo-elevator',
        component: 'Kapı motoru',
        failureProbability: 62,
        estimatedFailureDays: 52,
        acknowledged: false,
      ),
    ];
  }

  final rows = await Supabase.instance.client
      .from('predictive_alerts')
      .select(
        'id, elevator_id, predicted_component, failure_probability_percentage, '
        'estimated_failure_days, acknowledged, created_at',
      )
      .eq('acknowledged', false)
      .order('failure_probability_percentage', ascending: false)
      .limit(50);

  final list = (rows as List<dynamic>)
      .map((e) => PredictiveAlertUi.fromRow(Map<String, dynamic>.from(e as Map)))
      .toList();
  return list;
});

final cabinOccupancyProvider = FutureProvider.autoDispose<double>((ref) async {
  if (!isSupabaseConfigured) return 0.35;
  final rows = await Supabase.instance.client
      .from('elevators')
      .select('cabin_occupancy_percentage')
      .order('cabin_occupancy_updated_at', ascending: false)
      .limit(1);
  if (rows.isEmpty) return 0.0;
  final row = Map<String, dynamic>.from(rows.first as Map);
  final pct = (row['cabin_occupancy_percentage'] as num?)?.toDouble() ?? 0;
  return (pct / 100).clamp(0.0, 1.0);
});

Future<void> acknowledgePredictiveAlert(WidgetRef ref, String alertId) async {
  if (isSupabaseConfigured) {
    await Supabase.instance.client.rpc(
      'acknowledge_predictive_alert',
      params: {'p_alert_id': alertId},
    );
    ref.invalidate(predictiveAlertsProvider);
    return;
  }
  await ref.read(localMirrorRepositoryProvider).enqueueRpc(
    'acknowledge_predictive_alert',
    {'p_alert_id': alertId},
  );
  await ref.read(syncEngineProvider.notifier).flushQueue();
  ref.invalidate(predictiveAlertsProvider);
}
