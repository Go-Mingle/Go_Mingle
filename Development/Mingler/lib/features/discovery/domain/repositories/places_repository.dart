import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';

abstract class PlacesRepository {
  /// The address at [point], from OpenStreetMap through the API.
  Future<Either<Failure, PlaceAddress>> whereIs(GeoPoint point);
}
