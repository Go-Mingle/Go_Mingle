import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';

/// `PATCH me`, `PUT me/photo`, `DELETE me/photo`.
class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._dio);

  final Dio _dio;

  Future<MinglerModel> update(Map<String, Object> body) async {
    final res = await _dio.patch<dynamic>('me', data: body);
    return MinglerModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Future<MinglerModel> uploadPhoto(List<int> bytes, String contentType) async {
    final res = await _dio.put<dynamic>(
      'me/photo',
      data: Stream<List<int>>.fromIterable([bytes]),
      options: Options(contentType: contentType, headers: {Headers.contentLengthHeader: bytes.length}),
    );
    return MinglerModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Future<MinglerModel> removePhoto() async {
    final res = await _dio.delete<dynamic>('me/photo');
    return MinglerModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }
}
