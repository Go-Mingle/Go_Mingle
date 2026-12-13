import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/features/legal/presentation/widgets/legal_text_widget.dart';

void main() {
  test('links between the two documents stay inside the app; other web links go nowhere', () {
    expect(LegalText.routeFor('https://gomingle-admin.vercel.app/privacy'), AppRoutes.privacy);
    expect(LegalText.routeFor('https://gomingle-admin.vercel.app/terms'), AppRoutes.terms);
    expect(LegalText.routeFor('https://myaccount.google.com/permissions'), isNull);
    expect(LegalText.routeFor('mailto:someone@example.com'), isNull);
  });
}
