import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required String selected, required ValueChanged<String> onChanged, double width = 360}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: GoMingleTheme.dark(),
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: Align(
              alignment: Alignment.centerLeft,
              child: GmSegmented<String>(
                segments: const [
                  GmSegment(value: 'today', label: 'Today'),
                  GmSegment(value: 'week', label: 'This week'),
                  GmSegment(value: 'month', label: 'This month'),
                ],
                selected: selected,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // The test font draws every letter a full em wide, so the real labels look
  // wider here than on a phone; the sizes below allow for that.
  testWidgets('one compact row: narrower than the screen and easy to tap', (tester) async {
    await pump(tester, selected: 'today', onChanged: (_) {}, width: 480);
    final track = tester.getRect(find.byType(GmSegmented<String>));
    expect(track.width, lessThan(480), reason: 'sized to its labels, not the screen');
    expect(track.height, GmSegmented.height);
    expect(tester.getRect(find.text('Today')).top, tester.getRect(find.text('This month')).top);
  });

  testWidgets('tapping another option reports it; the selected one does nothing', (tester) async {
    final picked = <String>[];
    await pump(tester, selected: 'today', onChanged: picked.add);
    await tester.tap(find.text('This week'));
    await tester.tap(find.text('Today'));
    expect(picked, ['week']);
  });

  testWidgets('scrolls instead of overflowing on a very narrow screen', (tester) async {
    await pump(tester, selected: 'month', onChanged: (_) {}, width: 200);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(GmSegmented<String>)).width, lessThanOrEqualTo(200));
  });
}
