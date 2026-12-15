import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

void main() {
  testWidgets('chips in a Wrap are as wide as their labels and share a line', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GoMingleTheme.dark(),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: Wrap(
              spacing: 8,
              children: [
                for (final label in const ['Coffee', 'Books', 'Chai']) GmChip(label: label, isSelected: label == 'Books', onTap: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    final coffee = tester.getRect(find.widgetWithText(GmChip, 'Coffee'));
    final chai = tester.getRect(find.widgetWithText(GmChip, 'Chai'));
    expect(coffee.width, lessThan(150));
    expect(chai.top, coffee.top, reason: 'all three fit on one line');
  });
}
