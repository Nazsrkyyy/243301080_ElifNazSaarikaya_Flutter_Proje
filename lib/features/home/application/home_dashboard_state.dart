import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/dashboard_metric.dart';
import 'telemetry_series_notifier.dart';

/// Canlı titreşim serisinden türetilen metrikler (Aşama 4 panel).
final homeLiveMetricsProvider = Provider<List<DashboardMetric>>((ref) {
  final series = ref.watch(vibrationSeriesProvider);
  final vib = series.isEmpty ? 0.42 : series.last;
  final trend = series.length <= 6
      ? (series.isEmpty ? const [0.35, 0.38, 0.4, 0.41, 0.42, 0.43] : series)
      : series.sublist(series.length - 6);
  final motor = 7.8 + vib * 4.2;
  final motorTrend = trend.map((t) => 7.8 + t * 4.2).toList();
  return [
    DashboardMetric(
      label: 'Titreşim (normalize)',
      value: vib,
      trend: List<double>.from(trend),
    ),
    DashboardMetric(
      label: 'Motor akımı (A, tahmini)',
      value: motor,
      trend: motorTrend,
    ),
  ];
});

/// Aşama 4’te Supabase + gerçek IoT ile beslenecek; şimdilik örnek seri.
final homeVibrationSeriesProvider = Provider<List<double>>((ref) {
  return List.generate(20, (i) {
    final t = i / 3;
    return 0.28 + 0.06 * math.sin(t) + 0.004 * i;
  });
});
