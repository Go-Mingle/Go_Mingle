import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/discovery_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/location_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/recent_searches_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

Map<String, dynamic> _point(GeoPoint? p) => p == null ? const {} : {'lat': p.lat, 'lng': p.lng};

String? _blank(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

class DiscoveryRepositoryImpl implements DiscoveryRepository {
  const DiscoveryRepositoryImpl(this._remote);

  final DiscoveryRemoteDataSource _remote;

  @override
  Future<Either<Failure, PageOf<InterestTableCard>>> getTables(TableQuery q) => guard(() async {
        final (items, total) = await _remote.tables({
          ..._point(q.near),
          if (q.window != TableWindow.all) 'when': q.window.name,
          if (q.interestIds.isNotEmpty) 'interestIds': q.interestIds.join(','),
          if (_blank(q.text) != null) 'q': _blank(q.text),
          if (q.radiusKm != null && q.near != null) 'radiusKm': q.radiusKm,
          if (q.byDistance && q.near != null) 'sort': 'distance',
          'limit': q.limit,
          'offset': q.offset,
        });
        return PageOf(items: [for (final t in items) t.toEntity()], total: total);
      });

  @override
  Future<Either<Failure, PageOf<RestaurantCard>>> searchRestaurants(RestaurantQuery q) => guard(() async {
        final (items, total) = await _remote.restaurants({
          ..._point(q.near),
          if (_blank(q.text) != null) 'q': _blank(q.text),
          if (q.cuisines.isNotEmpty) 'cuisine': q.cuisines.join(','),
          if (q.amenityIds.isNotEmpty) 'amenityIds': q.amenityIds.join(','),
          if (q.radiusKm != null && q.near != null) 'radiusKm': q.radiusKm,
          'limit': q.limit,
          'offset': q.offset,
        });
        return PageOf(items: [for (final r in items) r.toEntity()], total: total);
      });

  @override
  Future<Either<Failure, List<RestaurantCard>>> getRestaurantsInBounds(GeoBounds b, {GeoPoint? near}) => guard(() async {
        final items = await _remote.inBounds({'north': b.north, 'south': b.south, 'east': b.east, 'west': b.west, ..._point(near)});
        return [for (final r in items) r.toEntity()];
      });

  @override
  Future<Either<Failure, RestaurantDetail>> getRestaurant(String id, {GeoPoint? near}) =>
      guard(() async => (await _remote.restaurant(id, _point(near))).toEntity());
}

class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl(this._source);

  final LocationDataSource _source;
  GeoPoint? _last;

  @override
  GeoPoint? get lastKnown => _last;

  @override
  Future<Either<Failure, GeoPoint>> currentPosition() async {
    try {
      final p = await _source.current();
      _last = GeoPoint(p.latitude, p.longitude);
      return Right(_last!);
    } on LocationDeniedException catch (e) {
      return Left(LocationFailure(message: 'Location permission is off.', isPermanentlyDenied: e.isPermanent));
    } on LocationOffException {
      return const Left(LocationFailure(message: 'Location services are turned off.'));
    } on CacheException catch (e) {
      return Left(LocationFailure(message: e.message));
    }
  }
}

class RecentSearchesRepositoryImpl implements RecentSearchesRepository {
  const RecentSearchesRepositoryImpl(this._local);

  final RecentSearchesLocalDataSource _local;

  @override
  List<String> read() => _local.read();

  @override
  Future<void> add(String query) => _local.add(query);

  @override
  Future<void> clear() => _local.clear();
}
