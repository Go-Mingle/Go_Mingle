import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/auth_models.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';

/// The answer to a correct code: a session, or a sign-up token.
class VerifyResponse {
  const VerifyResponse({this.session, this.signupToken});

  final AuthSessionModel? session;
  final String? signupToken;
}

/// `/mingler/api/v1/auth/*` and `/me`. Throws Dio errors; the repository maps them.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CodeDeliveryModel> requestCode(Map<String, dynamic> identity, String intent) async {
    final res = await _dio.post<dynamic>('auth/code', data: {...identity, 'intent': intent});
    return CodeDeliveryModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Future<VerifyResponse> verify(Map<String, dynamic> identity, String intent, String code) async {
    final res = await _dio.post<dynamic>('auth/verify', data: {...identity, 'intent': intent, 'code': code});
    final data = ApiClient.unwrap<Map<String, dynamic>>(res);
    if (data['isNew'] == true) return VerifyResponse(signupToken: data['signupToken'] as String);
    return VerifyResponse(session: AuthSessionModel.fromJson(data));
  }

  Future<AuthSessionModel> register(Map<String, dynamic> body) async {
    final res = await _dio.post<dynamic>('auth/register', data: body);
    return AuthSessionModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Future<MinglerModel> me() async {
    final res = await _dio.get<dynamic>('me');
    return MinglerModel.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Future<void> logout() => _dio.post<dynamic>('auth/logout');
}
