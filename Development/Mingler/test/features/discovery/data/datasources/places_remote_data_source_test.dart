import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/datasources/places_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';

void main() {
  test('parses response correctly', () {
    expect(
      PlacesRemoteDataSource.parse({'label': 'Clifton, Karachi', 'fullAddress': 'Khayaban-e-Seher, Clifton, Karachi', 'areaDistrict': 'Clifton', 'city': 'Karachi'}),
      const PlaceAddress(label: 'Clifton, Karachi', fullAddress: 'Khayaban-e-Seher, Clifton, Karachi', areaDistrict: 'Clifton', city: 'Karachi'),
    );
    expect(PlacesRemoteDataSource.parse({}), const PlaceAddress(label: '', fullAddress: '', areaDistrict: '', city: ''));
  });
}
