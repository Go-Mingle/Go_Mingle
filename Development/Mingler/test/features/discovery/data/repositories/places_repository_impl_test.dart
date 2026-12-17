import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/places_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/repositories/places_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements PlacesRemoteDataSource {}

void main() {
  const phase8 = PlaceAddress(label: 'Phase 8, Karachi', fullAddress: 'Phase 8, Karachi', areaDistrict: 'Phase 8', city: 'Karachi');
  late MockRemote remote;

  setUp(() => remote = MockRemote());

  test('returns Right on success', () async {
    when(() => remote.reverse(24.78, 67.06)).thenAnswer((_) async => phase8);
    expect((await PlacesRepositoryImpl(remote).whereIs(const GeoPoint(24.78, 67.06))).getRight().toNullable(), phase8);
  });

  test('returns Left<Failure> on exception', () async {
    when(() => remote.reverse(any(), any())).thenThrow(DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError));
    expect((await PlacesRepositoryImpl(remote).whereIs(const GeoPoint(1, 2))).getLeft().toNullable(), isA<Failure>());
  });
}
