import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Page background with a soft coloured glow in a corner for depth.
class Backdrop extends StatelessWidget {
  const Backdrop({
    super.key,
    required this.child,
    this.glow = AppColors.neon,
    this.alignment = Alignment.topRight,
  });

  final Widget child;
  final Color glow;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: alignment,
                radius: 1.0,
                colors: [glow.withValues(alpha: 0.16), Colors.transparent],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
