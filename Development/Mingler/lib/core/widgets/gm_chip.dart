import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// A selectable pill (interests, "Today", "1 km").
class GmChip extends StatelessWidget {
  const GmChip({required this.label, required this.isSelected, required this.onTap, this.height, super.key});

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? c.brandSoft : c.bgSecondary,
        shape: StadiumBorder(side: BorderSide(color: isSelected ? c.brand : c.borderSecondary)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: GmSpace.l, vertical: GmSpace.s),
            alignment: Alignment.center,
            child: Text(
              label,
              style: GmText.bodySEm.copyWith(color: isSelected ? c.brand : c.contentSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small filled badge on images and cards ("Shopping").
class GmBadge extends StatelessWidget {
  const GmBadge({required this.label, this.color, super.key});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return DecoratedBox(
      decoration: BoxDecoration(color: color ?? c.brandLight, borderRadius: BorderRadius.circular(GmRadius.pill)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: GmSpace.m, vertical: GmSpace.xs),
        child: Text(label, style: GmText.microEm.copyWith(color: c.onBrand)),
      ),
    );
  }
}
