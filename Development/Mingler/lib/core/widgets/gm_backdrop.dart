import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// The page background of the design: the base colour with a cool glow at
/// the upper left and a warm glow at the lower right.
class GmBackdrop extends StatelessWidget {
  const GmBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.bgPrimary),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.9, -0.35),
                  radius: 0.9,
                  colors: [c.glowCool.withValues(alpha: 0.25), c.bgPrimary.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.9, 0.55),
                  radius: 0.8,
                  colors: [c.glowWarm.withValues(alpha: 0.25), c.bgPrimary.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
