import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../app/theme/app_colors.dart';

/// NFC tarama için merkezde nabız halkaları + ikon.
class NfcPulseRings extends StatelessWidget {
  const NfcPulseRings({
    super.key,
    required this.active,
    required this.isDark,
  });

  final bool active;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final secondary = Theme.of(context).colorScheme.secondary;

    Widget ring(double size, Color color) {
      final base = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: active ? 0.55 : 0.22),
            width: 2,
          ),
        ),
      );
      if (!active) return base;
      return base
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(0.92, 0.92),
            end: const Offset(1.04, 1.04),
            duration: 1600.ms,
            curve: Curves.easeInOut,
          );
    }

    final icon = Icon(
      Icons.nfc_rounded,
      size: 88,
      color: active
          ? primary
          : primary.withValues(alpha: isDark ? 0.45 : 0.55),
    );

    return SizedBox(
      height: 260,
      width: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(220, secondary),
          ring(170, primary),
          ring(120, AppColors.neonCyan),
          if (active)
            icon
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(
                  duration: 1200.ms,
                  color: AppColors.neonMagenta.withValues(alpha: 0.28),
                )
          else
            icon,
        ],
      ),
    );
  }
}
