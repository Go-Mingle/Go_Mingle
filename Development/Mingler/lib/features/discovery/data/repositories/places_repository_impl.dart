import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/places_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/places_repository.dart';

class PlacesRepositoryImpl implements PlacesRepository {
  const PlacesRepositoryImpl(this._remote);

  final PlacesRemoteDataSource _remote;

  @override
  Future<Either<Failure, PlaceAddress>> whereIs(GeoPoint point) => guard(() => _remote.reverse(point.lat, point.lng));
}
