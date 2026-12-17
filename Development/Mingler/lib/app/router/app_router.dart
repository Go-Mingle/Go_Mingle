import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/app/view/app_shell.dart';
import 'package:gomingle_customer_mobile/core/di/injection.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/auth_flow_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/onboarding_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/code_page.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/identity_page.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/onboarding_pages.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/signup_email_page.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/splash_page.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/suspended_page.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/pages/welcome_page.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/explore_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/restaurant_detail_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/restaurants_list_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/search_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/tables_list_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/pages/explore_page.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/pages/home_page.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/pages/lists_pages.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/pages/restaurant_detail_page.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/pages/search_page.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/presentation/pages/legal_page.dart';
import 'package:gomingle_customer_mobile/features/permissions/presentation/bloc/permissions_cubit.dart';
import 'package:gomingle_customer_mobile/features/permissions/presentation/pages/permission_pages.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/pages/edit_profile_pages.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/pages/profile_page.dart';

/// Where the session state allows the Mingler to be; null = stay.
String? redirectFor(SessionState session, String location) {
  bool at(String prefix) => location == prefix || location.startsWith('$prefix/') || location.startsWith('$prefix?');
  final inAuth = at(AppRoutes.welcome) || at('/auth');
  final inOnboarding = at('/onboarding');
  final inWelcomeAboard = at('/welcome-aboard');
  // The Privacy Policy and Terms open from anywhere: welcome, onboarding, profile.
  if (at('/legal') && session is! SessionInitial && session is! SessionLoading) return null;
  return switch (session) {
    SessionInitial() || SessionLoading() => at(AppRoutes.splash) ? null : AppRoutes.splash,
    SessionSuspended() => at(AppRoutes.suspended) ? null : AppRoutes.suspended,
    SessionSigningUp() => inOnboarding ? null : AppRoutes.onboardingName,
    SessionAuthenticated(:final isNewAccount) when isNewAccount => inWelcomeAboard ? null : AppRoutes.permissionLocation,
    SessionAuthenticated() => (inAuth || inOnboarding || inWelcomeAboard || at(AppRoutes.splash) || at(AppRoutes.suspended)) ? AppRoutes.home : null,
    SessionGuest() => (at(AppRoutes.splash) || at(AppRoutes.suspended) || inOnboarding || inWelcomeAboard) ? AppRoutes.home : null,
    SessionUnauthenticated() => inAuth ? null : AppRoutes.welcome,
  };
}

class AppRouter {
  AppRouter({required SessionCubit session, required ThemeController themeController})
      : _session = session,
        _theme = themeController {
    router = GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: _StreamListenable(session.stream),
      redirect: (context, state) => redirectFor(_session.state, state.uri.toString()),
      routes: _routes,
    );
  }

  final SessionCubit _session;
  final ThemeController _theme;
  late final GoRouter router;

  static AuthIntent _intent(GoRouterState s) => s.pathParameters['intent'] == 'signin' ? AuthIntent.signin : AuthIntent.signup;

  List<RouteBase> get _routes => [
        GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashPage()),
        GoRoute(path: AppRoutes.welcome, builder: (_, __) => const WelcomePage()),
        GoRoute(path: AppRoutes.suspended, builder: (_, __) => const SuspendedPage()),
        GoRoute(path: AppRoutes.privacy, builder: (_, __) => const LegalPage(kind: LegalKind.privacy)),
        GoRoute(path: AppRoutes.terms, builder: (_, __) => const LegalPage(kind: LegalKind.terms)),
        ShellRoute(
          builder: (context, state, child) => BlocProvider(
            key: ValueKey(_intent(state)),
            create: (_) => AuthFlowCubit(intent: _intent(state), requestCode: getIt(), verifyCode: getIt()),
            child: child,
          ),
          routes: [
            GoRoute(
              path: '/auth/:intent',
              builder: (_, state) => IdentityPage(useEmail: state.uri.queryParameters['method'] == 'email'),
              routes: [
                GoRoute(path: 'email', builder: (_, __) => const SignupEmailPage()),
                GoRoute(path: 'code', builder: (_, __) => const CodePage()),
              ],
            ),
          ],
        ),
        ShellRoute(
          builder: (context, state, child) {
            final (token, name) = switch (_session.state) {
              SessionSigningUp(:final signupToken, :final suggestedName) => (signupToken, suggestedName),
              _ => ('', null),
            };
            return BlocProvider(
              key: ValueKey(token),
              create: (_) => OnboardingCubit(signupToken: token, register: getIt(), suggestedName: name),
              child: child,
            );
          },
          routes: [
            GoRoute(path: AppRoutes.onboardingName, builder: (_, __) => const OnboardingNamePage()),
            GoRoute(path: AppRoutes.onboardingDob, builder: (_, __) => const OnboardingDobPage()),
            GoRoute(path: AppRoutes.onboardingGender, builder: (_, __) => const OnboardingGenderPage()),
            GoRoute(path: AppRoutes.onboardingInterests, builder: (_, __) => const OnboardingInterestsPage()),
            GoRoute(path: AppRoutes.onboardingRestrictions, builder: (_, __) => const OnboardingRestrictionsPage()),
            GoRoute(path: AppRoutes.onboardingCuisines, builder: (_, __) => const OnboardingCuisinesPage()),
          ],
        ),
        ShellRoute(
          builder: (context, state, child) => BlocProvider(
            create: (_) => PermissionsCubit(location: getIt(), notifications: getIt()),
            child: child,
          ),
          routes: [
            GoRoute(path: AppRoutes.permissionLocation, builder: (_, __) => const LocationPermissionPage()),
            GoRoute(path: AppRoutes.permissionNotifications, builder: (_, __) => const NotificationPermissionPage()),
          ],
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (_, __) => BlocProvider(
                    create: (_) => HomeCubit(getTables: getIt(), getLocation: getIt(), getPlace: getIt()),
                    child: const HomePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.explore,
                  builder: (_, __) => BlocProvider(
                    create: (_) => ExploreCubit(inBounds: getIt(), getLocation: getIt()),
                    child: const ExplorePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (_, __) => BlocProvider(
                    create: (_) => ProfileCubit(update: getIt(), uploadPhoto: getIt(), removePhoto: getIt(), findMyArea: getIt()),
                    child: ValueListenableBuilder<ThemeMode>(
                      valueListenable: _theme,
                      builder: (_, mode, __) => ProfilePage(themeMode: mode, onThemeMode: _theme.setMode),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ShellRoute(
          builder: (context, state, child) => BlocProvider(
            create: (_) => ProfileCubit(update: getIt(), uploadPhoto: getIt(), removePhoto: getIt(), findMyArea: getIt()),
            child: child,
          ),
          routes: [
            GoRoute(path: AppRoutes.editProfile, builder: (_, __) => const EditProfilePage()),
            GoRoute(path: '${AppRoutes.editProfile}/interests', builder: (_, __) => const EditInterestsPage()),
            GoRoute(path: '${AppRoutes.editProfile}/food', builder: (_, __) => const EditFoodPage()),
          ],
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (_, __) => BlocProvider(
            create: (_) => SearchCubit(
              getTables: getIt(),
              searchRestaurants: getIt(),
              getRecent: getIt(),
              saveRecent: getIt(),
              clearRecent: getIt(),
              location: getIt(),
            ),
            child: const SearchPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.restaurants,
          builder: (_, __) => BlocProvider(
            create: (_) => RestaurantsListCubit(search: getIt(), location: getIt())..load(),
            child: const RestaurantsListPage(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) {
                final id = state.pathParameters['id']!;
                return BlocProvider(
                  create: (_) => RestaurantDetailCubit(getRestaurant: getIt(), location: getIt())..load(id),
                  child: RestaurantDetailPage(id: id),
                );
              },
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.tables,
          builder: (_, state) {
            final q = state.uri.queryParameters;
            final window = TableWindow.values.where((w) => w.name == q['when']).firstOrNull ?? TableWindow.all;
            final interests = (q['interests'] ?? '').split(',').where((s) => s.isNotEmpty).toList();
            final radius = double.tryParse(q['radiusKm'] ?? '');
            final title = radius != null
                ? 'home.nearMe'
                : (q['interests'] != null ? 'home.curatedGuest' : 'home.happeningNow');
            return BlocProvider(
              create: (_) => TablesListCubit(getTables: getIt(), location: getIt())..load(window: window, interestIds: interests, radiusKm: radius),
              child: Builder(
                builder: (context) => TablesListPage(
                  title: title.tr(),
                  reload: () => context.read<TablesListCubit>().load(window: window, interestIds: interests, radiusKm: radius),
                ),
              ),
            );
          },
        ),
      ];
}

/// Lets go_router re-run its redirect whenever the session changes.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
