import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// The segmented progress bar at the top of the onboarding steps.
class GmProgressSegments extends StatelessWidget {
  const GmProgressSegments({required this.total, required this.done, super.key});

  final int total;

  /// Segments filled, this step included.
  final int done;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Semantics(
      label: '$done / $total',
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: GmSpace.xs),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 4,
                decoration: BoxDecoration(
                  color: i < done ? c.accentSoft : c.bgTertiary,
                  borderRadius: BorderRadius.circular(GmRadius.pill),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
