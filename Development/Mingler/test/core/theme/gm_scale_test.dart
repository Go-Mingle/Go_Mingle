import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/theme/gm_scale.dart';

void main() {
  test('text keeps the design size on a design-width phone at normal font size', () {
    expect(GmScale.textFactor(width: 390, systemScale: 1), 1);
  });

  test('narrow phones shrink text a little, never below the floor', () {
    expect(GmScale.textFactor(width: 360, systemScale: 1), closeTo(360 / 390, 1e-9));
    expect(GmScale.textFactor(width: 280, systemScale: 1), GmScale.minWidthFactor);
  });

  test("a large phone font setting is honoured only up to what the layout holds", () {
    expect(GmScale.textFactor(width: 390, systemScale: 1.05), closeTo(1.05, 1e-9));
    expect(GmScale.textFactor(width: 390, systemScale: 1.6), GmScale.maxSystemText);
    expect(GmScale.textFactor(width: 412, systemScale: 0.7), GmScale.minSystemText);
  });
}
