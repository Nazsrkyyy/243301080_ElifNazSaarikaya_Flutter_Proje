import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Kabin doluluğu için basit “3B silindir” illüstrasyonu.
class OccupancyCylinder extends StatelessWidget {
  const OccupancyCylinder({
    super.key,
    required this.ratio,
    this.label = 'Kabin doluluk',
  });

  /// 0–1
  final double ratio;
  final String label;

  @override
  Widget build(BuildContext context) {
    final r = ratio.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          '${(r * 100).toStringAsFixed(0)}%',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          width: double.infinity,
          child: CustomPaint(
            painter: _CylinderPainter(
              fill: r,
              isDark: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        ),
      ],
    );
  }
}

class _CylinderPainter extends CustomPainter {
  _CylinderPainter({required this.fill, required this.isDark});

  final double fill;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.35;
    final left = (size.width - w) / 2;
    final topOvalH = 18.0;
    final bodyTop = topOvalH;
    final bodyH = size.height - topOvalH * 2;
    final bodyRect = Rect.fromLTWH(left, bodyTop, w, bodyH);

    final base = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06);
    final glow = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.neonCyan.withValues(alpha: 0.35),
          AppColors.neonMagenta.withValues(alpha: 0.25),
        ],
      ).createShader(bodyRect);

    // Gövde
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(10)),
      base,
    );

    final fillH = bodyH * fill;
    final fillRect = Rect.fromLTWH(left, bodyTop + bodyH - fillH, w, fillH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, const Radius.circular(10)),
      glow,
    );

    // Üst elips
    final topOval = Rect.fromLTWH(left, 0, w, topOvalH * 2);
    canvas.drawOval(
      topOval,
      Paint()
        ..color = isDark
            ? AppColors.spaceElevated
            : Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawOval(
      topOval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.neonCyan.withValues(alpha: 0.5),
    );

    // Alt elips
    final botOval = Rect.fromLTWH(left, size.height - topOvalH * 2, w, topOvalH * 2);
    canvas.drawOval(
      botOval,
      Paint()
        ..color = isDark
            ? AppColors.spaceElevated
            : Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawOval(
      botOval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.neonMagenta.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _CylinderPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.isDark != isDark;
}
