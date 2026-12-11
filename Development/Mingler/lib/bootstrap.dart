import 'dart:async';
import 'dart:developer';

import 'package:bloc/bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:gomingle_customer_mobile/core/cache_client/cache_client.dart';
import 'package:gomingle_customer_mobile/core/di/injection.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    // States can hold personal data: only the type is logged, in debug builds.
    if (kDebugMode) log('${bloc.runtimeType} → ${change.nextState.runtimeType}', name: 'Bloc');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (kDebugMode) log('onError(${bloc.runtimeType})', name: 'Bloc', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}

Future<void> bootstrap(FutureOr<Widget> Function(ThemeController) builder) async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  EasyLocalization.logger.enableBuildModes = [];
  await HiveCacheClient.initializeCache();
  final cache = HiveCacheClient();
  configureDependencies(cache: cache);
  final themeController = ThemeController(cache: cache);

  FlutterError.onError = (details) {
    if (kDebugMode) log(details.exceptionAsString(), stackTrace: details.stack);
  };
  Bloc.observer = const AppBlocObserver();

  runApp(await builder(themeController));
}
