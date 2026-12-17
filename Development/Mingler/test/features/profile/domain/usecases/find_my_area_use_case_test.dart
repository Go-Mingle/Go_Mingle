import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/places_repository.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/find_my_area_use_case.dart';
import 'package:mocktail/mocktail.dart';

class MockLocation extends Mock implements LocationRepository {}

class MockPlaces extends Mock implements PlacesRepository {}

void main() {
  const here = GeoPoint(24.78, 67.06);
  const phase8 = PlaceAddress(label: 'Phase 8, Karachi', fullAddress: 'Phase 8, Karachi', areaDistrict: 'Phase 8', city: 'Karachi');
  late MockLocation location;
  late MockPlaces places;

  setUpAll(() => registerFallbackValue(here));
  setUp(() {
    location = MockLocation();
    places = MockPlaces();
  });

  test('calls repository with correct params: names the area at the phone', () async {
    when(() => location.currentPosition()).thenAnswer((_) async => const Right(here));
    when(() => places.whereIs(here)).thenAnswer((_) async => const Right(phase8));
    expect((await FindMyAreaUseCase(location, places)()).getRight().toNullable(), phase8);
  });

  test('returns failure from repository: location off means no lookup', () async {
    when(() => location.currentPosition()).thenAnswer((_) async => const Left(LocationFailure(message: 'off')));
    expect((await FindMyAreaUseCase(location, places)()).getLeft().toNullable(), isA<LocationFailure>());
    verifyNever(() => places.whereIs(any()));
  });
}
