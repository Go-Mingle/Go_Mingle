import 'package:dio/dio.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/auth_models.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';

/// The answer to a correct code or a Google sign-in: a session, or a sign-up token.
class VerifyResponse {
  const VerifyResponse({this.session, this.signupToken, this.suggestedName});

  factory VerifyResponse.fromJson(Map<String, dynamic> data) => data['isNew'] == true
      ? VerifyResponse(signupToken: data['signupToken'] as String, suggestedName: data['suggestedName'] as String?)
      : VerifyResponse(session: AuthSessionModel.fromJson(data));

  final AuthSessionModel? session;
  final String? signupToken;
  final String? suggestedName;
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
    return VerifyResponse.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  /// Signs in or starts a sign-up with an ID token from Google's account sheet.
  Future<VerifyResponse> google(String idToken) async {
    final res = await _dio.post<dynamic>('auth/google', data: {'credential': idToken});
    return VerifyResponse.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
  }

  Uri googlePage(String state) => Uri.parse(_dio.options.baseUrl).resolve('auth/google').replace(queryParameters: {'state': state});

  /// Throws a 404 `GOOGLE_PENDING` until the browser has finished.
  Future<VerifyResponse> claimGoogle(String state) async {
    final res = await _dio.post<dynamic>('auth/google/claim', data: {'state': state});
    return VerifyResponse.fromJson(ApiClient.unwrap<Map<String, dynamic>>(res));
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
