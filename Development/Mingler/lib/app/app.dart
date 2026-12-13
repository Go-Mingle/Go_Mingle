import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gomingle_customer_mobile/app/router/app_router.dart';
import 'package:gomingle_customer_mobile/core/di/injection.dart';
import 'package:gomingle_customer_mobile/core/locale/locale_consts.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';

/// The Mingler app: app-scoped cubits (session, catalogue), localisation,
/// theme and router.
class App extends StatelessWidget {
  const App({required this.themeController, super.key});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      supportedLocales: kSupportedLocales,
      path: kLocaleAssetPath,
      fallbackLocale: kFallbackLocale,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => SessionCubit(restoreSession: getIt(), signOut: getIt(), repository: getIt())..restore(),
          ),
          BlocProvider(create: (_) => CatalogCubit(getIt())),
        ],
        child: AppView(themeController: themeController),
      ),
    );
  }
}

class AppView extends StatefulWidget {
  const AppView({required this.themeController, super.key});

  final ThemeController themeController;

  @override
  State<AppView> createState() => _AppViewState();
}

class _AppViewState extends State<AppView> {
  late final AppRouter _router = AppRouter(session: context.read<SessionCubit>(), themeController: widget.themeController);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: widget.themeController,
      builder: (context, mode, _) => MaterialApp.router(
        title: 'GoMingle',
        theme: GoMingleTheme.light(),
        darkTheme: GoMingleTheme.dark(),
        themeMode: mode,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        routerConfig: _router.router,
        builder: GmScale.builder,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
