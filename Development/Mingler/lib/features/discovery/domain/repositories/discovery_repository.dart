import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';

abstract class DiscoveryRepository {
  Future<Either<Failure, PageOf<InterestTableCard>>> getTables(TableQuery query);

  Future<Either<Failure, PageOf<RestaurantCard>>> searchRestaurants(RestaurantQuery query);

  Future<Either<Failure, List<RestaurantCard>>> getRestaurantsInBounds(GeoBounds bounds, {GeoPoint? near});

  Future<Either<Failure, RestaurantDetail>> getRestaurant(String id, {GeoPoint? near});
}

abstract class LocationRepository {
  /// Asks for permission if needed, then reads the device position.
  Future<Either<Failure, GeoPoint>> currentPosition();

  /// The last position read this session, if any.
  GeoPoint? get lastKnown;
}

abstract class RecentSearchesRepository {
  List<String> read();

  Future<void> add(String query);

  Future<void> clear();
}
