import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

class GetRestaurantsInBoundsUseCase {
  const GetRestaurantsInBoundsUseCase(this._repository);

  final DiscoveryRepository _repository;

  Future<Either<Failure, List<RestaurantCard>>> call(GeoBounds bounds, {GeoPoint? near}) =>
      _repository.getRestaurantsInBounds(bounds, near: near);
}
