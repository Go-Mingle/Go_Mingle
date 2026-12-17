import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/places_repository.dart';

class GetPlaceAddressUseCase {
  const GetPlaceAddressUseCase(this._repository);

  final PlacesRepository _repository;

  Future<Either<Failure, PlaceAddress>> call(GeoPoint point) => _repository.whereIs(point);
}
