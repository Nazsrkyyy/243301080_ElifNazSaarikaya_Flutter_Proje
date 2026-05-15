import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/cyber_background.dart';
import '../application/dashboard_providers.dart';
import 'widgets/openai_risk_assistant_card.dart';
import 'widgets/occupancy_cylinder.dart';
import 'widgets/predictive_alert_tile.dart';

class PredictiveDashboardPage extends ConsumerWidget {
  const PredictiveDashboardPage({super.key});

  static const routePath = '/ai';
  static const routeName = 'ai';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(predictiveAlertsProvider);
    final occupancy = ref.watch(cabinOccupancyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CyberBackground(
      isDark: isDark,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(predictiveAlertsProvider);
          ref.invalidate(cabinOccupancyProvider);
          await ref.read(predictiveAlertsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const OpenAiRiskAssistantCard(),
                  const SizedBox(height: 20),
                  occupancy.when(
                    data: (v) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: OccupancyCylinder(
                          ratio: v,
                          label: 'Kabin doluluğu',
                        ),
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 450.ms)
                        .scale(
                          begin: const Offset(0.96, 0.96),
                          curve: Curves.easeOutCubic,
                        ),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 24),
                  alerts.when(
                    data: (list) {
                      if (list.isEmpty) {
                        return const SizedBox(height: 24);
                      }
                      return Column(
                        children: [
                          for (var i = 0; i < list.length; i++)
                            PredictiveAlertTile(
                              alert: list[i],
                              isDark: isDark,
                              animationIndex: i,
                              onAcknowledge: () =>
                                  acknowledgePredictiveAlert(ref, list[i].id),
                            ),
                        ],
                      );
                    },
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text('Yükleme hatası: $e'),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
