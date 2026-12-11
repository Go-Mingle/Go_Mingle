import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/models/discovery_models.dart';

/// `GET tables`, `restaurants`, `restaurants/map`, `restaurants/:id` (public).
class DiscoveryRemoteDataSource {
  const DiscoveryRemoteDataSource(this._dio);

  final Dio _dio;

  static List<Map<String, dynamic>> _items(Map<String, dynamic> data) =>
      [for (final i in (data['items'] as List<dynamic>? ?? const [])) Map<String, dynamic>.from(i as Map)];

  Future<(List<InterestTableModel>, int)> tables(Map<String, dynamic> query) async {
    final res = await _dio.get<dynamic>('tables', queryParameters: query);
    final data = ApiClient.unwrap<Map<String, dynamic>>(res);
    return ([for (final i in _items(data)) InterestTableModel.fromJson(i)], (data['total'] as num?)?.toInt() ?? 0);
  }

  Future<(List<RestaurantCardModel>, int)> restaurants(Map<String, dynamic> query) async {
    final res = await _dio.get<dynamic>('restaurants', queryParameters: query);
    final data = ApiClient.unwrap<Map<String, dynamic>>(res);
    return ([for (final i in _items(data)) RestaurantCardModel.fromJson(i)], (data['total'] as num?)?.toInt() ?? 0);
  }

  Future<List<RestaurantCardModel>> inBounds(Map<String, dynamic> query) async {
    final res = await _dio.get<dynamic>('restaurants/map', queryParameters: query);
    return [for (final i in _items(ApiClient.unwrap<Map<String, dynamic>>(res))) RestaurantCardModel.fromJson(i)];
  }

  Future<RestaurantDetailModel> restaurant(String id, Map<String, dynamic> query) async {
    final res = await _dio.get<dynamic>('restaurants/${Uri.encodeComponent(id)}', queryParameters: query);
    return RestaurantDetailModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }
}
