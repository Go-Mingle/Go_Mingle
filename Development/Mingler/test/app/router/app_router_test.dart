import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/app/router/app_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('redirectFor', () {
    test('waits on the splash while the session is checked', () {
      expect(redirectFor(const SessionState.initial(), AppRoutes.home), AppRoutes.splash);
      expect(redirectFor(const SessionState.loading(), AppRoutes.splash), isNull);
    });

    test('keeps signed-out users on the welcome and sign-in screens', () {
      const out = SessionState.unauthenticated();
      expect(redirectFor(out, AppRoutes.home), AppRoutes.welcome);
      expect(redirectFor(out, '/auth/signup?method=email'), isNull);
      expect(redirectFor(out, '/auth/signin/code'), isNull);
    });

    test('sends a verified sign-up through onboarding, then the permission screens', () {
      expect(redirectFor(const SessionState.signingUp(signupToken: 't'), '/auth/signup/code'), AppRoutes.onboardingName);
      expect(redirectFor(const SessionState.signingUp(signupToken: 't'), AppRoutes.onboardingGender), isNull);
      const fresh = SessionState.authenticated(mingler: sara, isNewAccount: true);
      expect(redirectFor(fresh, AppRoutes.onboardingCuisines), AppRoutes.permissionLocation);
      expect(redirectFor(fresh, AppRoutes.permissionNotifications), isNull);
    });

    test('signed-in Minglers land on Home and can go anywhere in the app', () {
      const signedIn = SessionState.authenticated(mingler: sara);
      expect(redirectFor(signedIn, AppRoutes.splash), AppRoutes.home);
      expect(redirectFor(signedIn, '/auth/signin'), AppRoutes.home);
      expect(redirectFor(signedIn, AppRoutes.restaurant('r-1')), isNull);
      expect(redirectFor(signedIn, AppRoutes.editProfile), isNull);
    });

    test('guests browse; a suspension shows the notice', () {
      expect(redirectFor(const SessionState.guest(), AppRoutes.splash), AppRoutes.home);
      expect(redirectFor(const SessionState.guest(), AppRoutes.explore), isNull);
      expect(redirectFor(const SessionState.guest(), '/auth/signup'), isNull);
      expect(redirectFor(const SessionState.suspended(), AppRoutes.home), AppRoutes.suspended);
    });
  });
}
