import 'package:get_it/get_it.dart';
import 'package:gomingle_customer_mobile/core/cache_client/cache_client.dart';
import 'package:gomingle_customer_mobile/core/config/api_environment.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/google_native_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/token_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/collect_google_sign_in_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/google_sign_in_page_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/register_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/request_code_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/restore_session_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/verify_code_use_case.dart';
import 'package:gomingle_customer_mobile/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/usecases/get_catalog_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/discovery_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/location_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/places_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/recent_searches_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/repositories/discovery_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/repositories/places_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/places_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/clear_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_current_location_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_place_address_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_restaurant_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_restaurants_in_bounds_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/save_recent_search_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/search_restaurants_use_case.dart';
import 'package:gomingle_customer_mobile/features/legal/data/datasources/legal_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/legal/data/repositories/legal_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/repositories/legal_repository.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/usecases/get_legal_document_use_case.dart';
import 'package:gomingle_customer_mobile/features/permissions/data/repositories/permissions_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/repositories/permissions_repository.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/usecases/request_location_permission_use_case.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/usecases/request_notification_permission_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/find_my_area_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/remove_photo_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/update_profile_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/upload_photo_use_case.dart';

final getIt = GetIt.instance;

/// Registers data sources, repositories and use cases. Cubits are created
/// where they are provided (app scope or per route) from these.
void configureDependencies({required CacheClient cache}) {
  final tokens = TokenLocalDataSource();
  final api = ApiClient(tokens: tokens);
  getIt
    ..registerSingleton<CacheClient>(cache)
    ..registerSingleton<TokenLocalDataSource>(tokens)
    ..registerSingleton<ApiClient>(api)
    // Auth
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remote: AuthRemoteDataSource(api.dio),
        tokens: tokens,
        sessionExpired: api.signedOut,
        google: GoogleNativeDataSource(serverClientId: ApiEnvironment.googleServerClientId),
      ),
    )
    ..registerFactory(() => RequestCodeUseCase(getIt()))
    ..registerFactory(() => VerifyCodeUseCase(getIt()))
    ..registerFactory(() => RegisterUseCase(getIt()))
    ..registerFactory(() => RestoreSessionUseCase(getIt()))
    ..registerFactory(() => SignOutUseCase(getIt()))
    ..registerFactory(() => GoogleSignInPageUseCase(getIt()))
    ..registerFactory(() => CollectGoogleSignInUseCase(getIt()))
    ..registerFactory(() => SignInWithGoogleUseCase(getIt()))
    // Catalogue
    ..registerLazySingleton<CatalogRepository>(() => CatalogRepositoryImpl(CatalogRemoteDataSource(api.dio)))
    ..registerFactory(() => GetCatalogUseCase(getIt()))
    // Discovery
    ..registerLazySingleton<DiscoveryRepository>(() => DiscoveryRepositoryImpl(DiscoveryRemoteDataSource(api.dio)))
    ..registerLazySingleton<PlacesRepository>(() => PlacesRepositoryImpl(PlacesRemoteDataSource(api.dio)))
    ..registerFactory(() => GetPlaceAddressUseCase(getIt()))
    ..registerFactory(() => FindMyAreaUseCase(getIt(), getIt()))
    ..registerLazySingleton<LocationRepository>(() => LocationRepositoryImpl(const LocationDataSource()))
    ..registerLazySingleton<RecentSearchesRepository>(() => RecentSearchesRepositoryImpl(RecentSearchesLocalDataSource(cache)))
    ..registerFactory(() => GetTablesUseCase(getIt()))
    ..registerFactory(() => SearchRestaurantsUseCase(getIt()))
    ..registerFactory(() => GetRestaurantsInBoundsUseCase(getIt()))
    ..registerFactory(() => GetRestaurantUseCase(getIt()))
    ..registerFactory(() => GetCurrentLocationUseCase(getIt()))
    ..registerFactory(() => GetRecentSearchesUseCase(getIt()))
    ..registerFactory(() => SaveRecentSearchUseCase(getIt()))
    ..registerFactory(() => ClearRecentSearchesUseCase(getIt()))
    // Profile
    ..registerLazySingleton<ProfileRepository>(() => ProfileRepositoryImpl(ProfileRemoteDataSource(api.dio)))
    ..registerFactory(() => UpdateProfileUseCase(getIt()))
    ..registerFactory(() => UploadPhotoUseCase(getIt()))
    ..registerFactory(() => RemovePhotoUseCase(getIt()))
    // Permissions
    ..registerLazySingleton<LegalRepository>(() => LegalRepositoryImpl(const LegalLocalDataSource()))
    ..registerFactory(() => GetLegalDocumentUseCase(getIt()))
    ..registerLazySingleton<PermissionsRepository>(() => const PermissionsRepositoryImpl())
    ..registerFactory(() => RequestLocationPermissionUseCase(getIt()))
    ..registerFactory(() => RequestNotificationPermissionUseCase(getIt()));
}
