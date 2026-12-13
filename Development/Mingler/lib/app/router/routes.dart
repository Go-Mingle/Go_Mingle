import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';

/// Every route of the app in one place.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const suspended = '/suspended';

  /// `/auth/signup` or `/auth/signin`, with `?method=email` for email.
  static String auth(AuthIntent intent, {bool email = false}) => '/auth/${intent.name}${email ? '?method=email' : ''}';
  static String authEmail(AuthIntent intent) => '/auth/${intent.name}/email';
  static String authCode(AuthIntent intent) => '/auth/${intent.name}/code';

  static const onboardingName = '/onboarding/name';
  static const onboardingDob = '/onboarding/dob';
  static const onboardingGender = '/onboarding/gender';
  static const onboardingInterests = '/onboarding/interests';
  static const onboardingRestrictions = '/onboarding/restrictions';
  static const onboardingCuisines = '/onboarding/cuisines';
  static const permissionLocation = '/welcome-aboard/location';
  static const permissionNotifications = '/welcome-aboard/notifications';

  static const home = '/home';
  static const explore = '/explore';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const search = '/search';
  static const restaurants = '/restaurants';
  static String restaurant(String id) => '/restaurants/$id';
  static const tables = '/tables';
  static const privacy = '/legal/privacy';
  static const terms = '/legal/terms';

  static const onboardingSteps = [onboardingName, onboardingDob, onboardingGender, onboardingInterests, onboardingRestrictions, onboardingCuisines];
}
