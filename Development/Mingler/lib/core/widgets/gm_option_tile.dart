import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// A full-width choice row with a round check (gender, restrictions, cuisines).
class GmOptionTile extends StatelessWidget {
  const GmOptionTile({required this.label, required this.isSelected, required this.onTap, super.key});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? c.brandSoft : c.bgInput,
        shape: StadiumBorder(side: BorderSide(color: isSelected ? c.brand : c.borderSecondary)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GmSpace.l + 4, vertical: GmSpace.l + 2),
            child: Row(
              children: [
                Expanded(child: Text(label, style: GmText.bodySEm.copyWith(color: c.contentPrimary))),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? c.brand : Colors.transparent,
                    border: Border.all(color: isSelected ? c.brand : c.contentTertiary, width: 1.5),
                  ),
                  child: isSelected ? Icon(Icons.check_rounded, size: 15, color: c.onBrand) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
