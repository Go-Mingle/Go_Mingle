import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/places_repository.dart';

/// The phone's position, then the city and area there (GM-375): fills the
/// profile without typing.
class FindMyAreaUseCase {
  const FindMyAreaUseCase(this._location, this._places);

  final LocationRepository _location;
  final PlacesRepository _places;

  Future<Either<Failure, PlaceAddress>> call() async {
    final point = await _location.currentPosition();
    return point.fold((f) async => Left(f), _places.whereIs);
  }
}
