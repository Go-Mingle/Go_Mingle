import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/catalog/data/models/catalog_model.dart';

class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CatalogModel> getCatalog() async {
    final res = await _dio.get<dynamic>('catalog');
    return CatalogModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }
}
