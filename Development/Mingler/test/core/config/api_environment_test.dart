import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/config/api_environment.dart';

void main() {
  test('every flavor points at the Mingler API and ends with a slash', () {
    for (final env in ApiEnvironment.values) {
      expect(env.resolvedBaseUrl, endsWith('/mingler/api/v1/'));
    }
    expect(ApiEnvironment.production.resolvedBaseUrl, startsWith('https://gomingle-api.vercel.app/'));
    expect(ApiEnvironment.development.isDevelopment, isTrue);
  });
}
