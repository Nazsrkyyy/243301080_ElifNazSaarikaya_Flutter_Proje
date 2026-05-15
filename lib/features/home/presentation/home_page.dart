import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/widgets/cyber_background.dart';
import '../../maintenance_schedule/presentation/maintenance_schedule_page.dart';
import '../../nfc/presentation/nfc_reader_page.dart';
import '../application/home_dashboard_state.dart';
import '../application/telemetry_series_notifier.dart';
import '../domain/entities/dashboard_metric.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const routePath = '/home';
  static const routeName = 'home';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = ref.watch(vibrationSeriesProvider);
    final metrics = ref.watch(homeLiveMetricsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CyberBackground(
      isDark: isDark,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  'Kontrol paneli',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Telemetri: çevrimdışı SQLite + çevrimiçi Supabase Realtime',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go(MaintenanceSchedulePage.routePath),
                    icon: const Icon(Icons.event_note_outlined, size: 20),
                    label: const Text('Bakım takibi: iş emirleri ve periyodik süreler'),
                  ),
                ),
                const SizedBox(height: 8),
                _TwinHeroCard(
                  isDark: isDark,
                  onNfcTap: () => context.push(NfcReaderPage.routePath),
                )
                    .animate()
                    .fadeIn(duration: 450.ms, curve: Curves.easeOutCubic)
                    .slideY(begin: 0.06, curve: Curves.easeOutCubic),
                const SizedBox(height: 20),
                _GlassMetricRow(metrics: metrics, isDark: isDark)
                    .animate(delay: 80.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.05),
                const SizedBox(height: 20),
                _TelemetryChartCard(series: series, isDark: isDark)
                    .animate(delay: 140.ms)
                    .fadeIn(duration: 550.ms)
                    .slideY(begin: 0.05),
                const SizedBox(height: 20),
                _ShimmerInsightCard(isDark: isDark)
                    .animate(delay: 200.ms)
                    .fadeIn(duration: 600.ms),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _TwinHeroCard extends StatelessWidget {
  const _TwinHeroCard({required this.isDark, this.onNfcTap});

  final bool isDark;
  final VoidCallback? onNfcTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        return GlassmorphicContainer(
          width: c.maxWidth,
          height: onNfcTap != null ? 210 : 168,
          borderRadius: 24,
          blur: 22,
          border: 1.2,
          linearGradient: LinearGradient(
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.white.withValues(alpha: 0.02),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.65),
                    Colors.white.withValues(alpha: 0.35),
                  ],
          ),
          borderGradient: LinearGradient(
            colors: [
              scheme.primary.withValues(alpha: 0.55),
              scheme.secondary.withValues(alpha: 0.45),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Lottie.asset(
                    'assets/lottie/digital_twin_pulse.json',
                    repeat: true,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.hub_outlined,
                      size: 72,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Dijital ikiz',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'NFC etiketi okuyarak asansörü tanıyın; eşleşen kayıt bakım formuna aktarılır.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (onNfcTap != null) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton.tonalIcon(
                            onPressed: onNfcTap,
                            icon: const Icon(Icons.nfc_rounded),
                            label: const Text('NFC ile oku'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GlassMetricRow extends StatelessWidget {
  const _GlassMetricRow({required this.metrics, required this.isDark});

  final List<DashboardMetric> metrics;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < metrics.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == metrics.length - 1 ? 0 : 12),
              child: LayoutBuilder(
                builder: (context, c) {
                  final m = metrics[i];
                  return GlassmorphicContainer(
                    width: c.maxWidth,
                    height: 112,
                    borderRadius: 20,
                    blur: 18,
                    border: 1,
                    linearGradient: LinearGradient(
                      colors: isDark
                          ? [
                              Colors.white.withValues(alpha: 0.07),
                              Colors.white.withValues(alpha: 0.02),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.7),
                              Colors.white.withValues(alpha: 0.4),
                            ],
                    ),
                    borderGradient: LinearGradient(
                      colors: [
                        scheme.tertiary.withValues(alpha: 0.4),
                        scheme.primary.withValues(alpha: 0.35),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.label,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const Spacer(),
                          Text(
                            m.value.toStringAsFixed(2),
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: scheme.primary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _TelemetryChartCard extends StatelessWidget {
  const _TelemetryChartCard({required this.series, required this.isDark});

  final List<double> series;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spots = <FlSpot>[
      for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), series[i]),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        return GlassmorphicContainer(
          width: c.maxWidth,
          height: 220,
          borderRadius: 22,
          blur: 20,
          border: 1,
          linearGradient: LinearGradient(
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: 0.07),
                    Colors.white.withValues(alpha: 0.02),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.72),
                    Colors.white.withValues(alpha: 0.38),
                  ],
          ),
          borderGradient: LinearGradient(
            colors: [
              scheme.primary.withValues(alpha: 0.5),
              scheme.secondary.withValues(alpha: 0.35),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Canlı telemetri (örnek)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Aşama 3: Supabase Realtime ile ivmeölçer akışı',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 0.05,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: scheme.outline.withValues(alpha: 0.15),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: const FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: scheme.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: scheme.primary.withValues(alpha: 0.12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShimmerInsightCard extends StatelessWidget {
  const _ShimmerInsightCard({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    final hi = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08);
    return Shimmer.fromColors(
      baseColor: isDark ? Colors.white.withValues(alpha: 0.06) : hi,
      highlightColor: isDark ? Colors.white.withValues(alpha: 0.14) : Colors.white,
      period: const Duration(milliseconds: 1600),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: base,
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          'İş emirleri, periyodik bakım tarihleri ve son raporlar için “Takip” sekmesine bakın.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
