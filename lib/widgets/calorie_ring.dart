import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Animated circular progress for calories (consumed vs target).
/// Turns red once the target is exceeded.
class CalorieRing extends StatelessWidget {
  const CalorieRing({
    super.key,
    required this.consumed,
    required this.target,
    this.size = 150,
  });

  final double consumed;
  final int target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : consumed / target;
    final over = progress > 1;
    final remaining = target - consumed;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(
              progress: value,
              color: over ? AppColors.danger : AppColors.neon,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    fmtInt(consumed),
                    style: TextStyle(
                      fontSize: size * 0.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'of ${fmtInt(target)} kcal',
                    style: AppText.caption.copyWith(fontSize: size * 0.085),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    over
                        ? '${fmtInt(-remaining)} over'
                        : '${fmtInt(remaining)} left',
                    style: TextStyle(
                      fontSize: size * 0.085,
                      fontWeight: FontWeight.w700,
                      color: over ? AppColors.danger : AppColors.neon,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress; // 0..1
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.surfaceAlt;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);

    if (progress <= 0) return;

    final sweep = math.pi * 2 * progress;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: [color.withValues(alpha: 0.55), color],
        transform: const GradientRotation(0),
      ).createShader(rect);

    canvas.drawArc(arcRect, -math.pi / 2, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
