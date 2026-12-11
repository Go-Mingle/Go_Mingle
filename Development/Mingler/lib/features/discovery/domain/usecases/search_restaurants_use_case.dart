import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

class SearchRestaurantsUseCase {
  const SearchRestaurantsUseCase(this._repository);

  final DiscoveryRepository _repository;

  Future<Either<Failure, PageOf<RestaurantCard>>> call(RestaurantQuery query) => _repository.searchRestaurants(query);
}
