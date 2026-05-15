import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../domain/predictive_alert_ui.dart';

class PredictiveAlertTile extends StatelessWidget {
  const PredictiveAlertTile({
    super.key,
    required this.alert,
    required this.isDark,
    required this.onAcknowledge,
    this.animationIndex = 0,
  });

  final PredictiveAlertUi alert;
  final bool isDark;
  final VoidCallback onAcknowledge;
  final int animationIndex;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final risk = (alert.failureProbability / 100).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isDark ? 0 : 1,
      color: scheme.errorContainer.withValues(
        alpha: isDark ? 0.38 : 0.52,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: scheme.error.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.engineering_outlined, color: scheme.error, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.component,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Asansör: ${alert.elevatorId}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer.withValues(alpha: 0.85),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Arıza olasılığı',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: risk,
                minHeight: 10,
                backgroundColor: scheme.surface.withValues(alpha: 0.35),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Color.lerp(scheme.tertiary, scheme.error, risk) ?? scheme.error,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${alert.failureProbability.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  'Tahmini: ${alert.estimatedFailureDays ?? '—'} gün',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: onAcknowledge,
                child: const Text('Onayla'),
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: (60 * animationIndex).ms)
        .fadeIn(duration: 420.ms, curve: Curves.easeOutCubic)
        .slideX(begin: 0.04, curve: Curves.easeOutCubic);
  }
}
