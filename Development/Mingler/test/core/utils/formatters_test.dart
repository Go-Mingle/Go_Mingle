import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/utils/formatters.dart';

void main() {
  test('prices, distances, days and times read as in the design', () {
    expect(GmFormat.price(8000), 'Rs 8,000');
    expect(GmFormat.price(3199.6), 'Rs 3,200');
    expect(GmFormat.distance(0.24), '0.2 km');
    expect(GmFormat.distance(12), '12 km');
    expect(GmFormat.day('2026-10-24'), 'Sat, Oct 24');
    expect(GmFormat.time('19:30'), '7:30 PM');
    expect(GmFormat.timeRange('16:00', 60), '4:00 PM – 5:00 PM');
    expect(GmFormat.timeRange('16:00', null), '4:00 PM');
  });
}
