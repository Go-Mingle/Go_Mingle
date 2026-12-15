import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// One option of a [GmSegmented].
class GmSegment<T> {
  const GmSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// A compact single-choice switch: one rounded track with a few short
/// options, as wide as its labels ("Today | This week | This month").
/// Used where exactly one option is always on, such as Home's period and
/// distance filters; chips stay for multi-select and long lists.
///
/// Each option is 44 high to stay easy to tap; the highlight sits inside it.
class GmSegmented<T> extends StatelessWidget {
  const GmSegmented({required this.segments, required this.selected, required this.onChanged, super.key});

  final List<GmSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // As wide as its labels; on a very narrow phone or a large font setting it
    // scrolls sideways rather than overflowing or cutting a label.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: _track(c, reduceMotion),
    );
  }

  Widget _track(GmColors c, bool reduceMotion) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(GmRadius.pill),
        border: Border.all(color: c.borderSecondary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in segments)
            Semantics(
              button: true,
              selected: s.value == selected,
              inMutuallyExclusiveGroup: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(GmRadius.pill),
                onTap: s.value == selected ? null : () => onChanged(s.value),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: AnimatedContainer(
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(horizontal: GmSpace.ml),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.value == selected ? c.brandSoft : Colors.transparent,
                      borderRadius: BorderRadius.circular(GmRadius.pill),
                      border: Border.all(color: s.value == selected ? c.brand : Colors.transparent),
                    ),
                    child: Text(
                      s.label,
                      maxLines: 1,
                      style: GmText.microEm.copyWith(fontSize: 13, color: s.value == selected ? c.brand : c.contentSecondary),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
