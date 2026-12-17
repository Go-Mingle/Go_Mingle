import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';

/// `GET places/reverse?lat=&lng=` (public).
class PlacesRemoteDataSource {
  const PlacesRemoteDataSource(this._dio);

  final Dio _dio;

  static PlaceAddress parse(Map<String, dynamic> data) => PlaceAddress(
        label: data['label'] as String? ?? '',
        fullAddress: data['fullAddress'] as String? ?? '',
        areaDistrict: data['areaDistrict'] as String? ?? '',
        city: data['city'] as String? ?? '',
      );

  Future<PlaceAddress> reverse(double lat, double lng) async {
    final res = await _dio.get<dynamic>('places/reverse', queryParameters: {'lat': lat, 'lng': lng});
    return parse(ApiClient.unwrap<Map<String, dynamic>>(res));
  }
}
