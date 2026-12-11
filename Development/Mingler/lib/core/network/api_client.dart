import 'dart:async';
import 'dart:developer' as dev;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:gomingle_customer_mobile/core/config/api_environment.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:gomingle_customer_mobile/core/network/token_provider.dart';

/// Builds the app's Dio client: base URL per flavor, the Mingler's access
/// token on every request, one refresh when it has expired.
class ApiClient {
  ApiClient({
    required TokenProvider tokens,
    Dio? dio,
    Dio? refreshDio,
  })  : _tokens = tokens,
        dio = dio ?? Dio(_options()),
        _refreshDio = refreshDio ?? Dio(_options()) {
    this.dio.interceptors.add(
          QueuedInterceptorsWrapper(onRequest: _onRequest, onError: _onError),
        );
    if (kDebugMode) {
      this.dio.interceptors.add(
            LogInterceptor(
              requestHeader: false,
              requestBody: false,
              responseBody: false,
              logPrint: (o) => dev.log(o.toString(), name: 'ApiClient'),
            ),
          );
    }
  }

  final Dio dio;
  final Dio _refreshDio;
  final TokenProvider _tokens;
  final StreamController<void> _signedOut = StreamController<void>.broadcast();

  /// Fires when the session can no longer be refreshed.
  Stream<void> get signedOut => _signedOut.stream;

  static BaseOptions _options() => BaseOptions(
        baseUrl: ApiEnvironment.current.resolvedBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      );

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _tokens.readAccessToken();
    if (token != null && token.isNotEmpty) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  Future<void> _onError(DioException err, ErrorInterceptorHandler handler) async {
    final code = _errorCode(err.response?.data);
    final isRetry = err.requestOptions.extra['retried'] == true;
    if (err.response?.statusCode != 401 || code != 'ERR_TOKEN_EXPIRED' || isRetry) {
      return handler.next(err);
    }
    final refreshed = await _refresh();
    if (!refreshed) return handler.next(err);
    try {
      final token = await _tokens.readAccessToken();
      final options = err.requestOptions
        ..headers['Authorization'] = 'Bearer $token'
        ..extra['retried'] = true;
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<bool> _refresh() async {
    final refreshToken = await _tokens.readRefreshToken();
    if (refreshToken == null) return false;
    try {
      final res = await _refreshDio.post<Map<String, dynamic>>(
        'auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = res.data?['data'] as Map<String, dynamic>?;
      final access = data?['accessToken'] as String?;
      final refresh = data?['refreshToken'] as String?;
      if (access == null || refresh == null) throw const FormatException('No tokens');
      await _tokens.saveTokens(accessToken: access, refreshToken: refresh);
      return true;
    } on Object {
      await _tokens.clear();
      _signedOut.add(null);
      return false;
    }
  }

  static String? _errorCode(Object? body) {
    if (body is Map && body['error'] is Map) return (body['error'] as Map)['code'] as String?;
    return null;
  }

  /// Turns any Dio error into a [ServerException] or [NetworkException].
  static Exception toException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const NetworkException();
      case DioExceptionType.badCertificate:
      case DioExceptionType.badResponse:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        break;
    }
    final body = e.response?.data;
    final error = body is Map && body['error'] is Map ? Map<String, dynamic>.from(body['error'] as Map) : <String, dynamic>{};
    final details = error['details'] is Map ? Map<String, dynamic>.from(error['details'] as Map) : <String, dynamic>{};
    final rawFields = details['fields'];
    final fields = rawFields is Map ? rawFields.map((k, v) => MapEntry(k.toString(), v.toString())) : <String, String>{};
    if (e.response == null) return const NetworkException();
    return ServerException(
      message: (error['message'] as String?) ?? 'Something went wrong. Please try again.',
      code: error['code'] as String?,
      statusCode: e.response?.statusCode,
      fields: fields,
      details: details,
    );
  }

  /// The `data` of a `{ success, data }` answer.
  static T unwrap<T>(Response<dynamic> res) {
    final body = res.data;
    if (body is Map && body.containsKey('data')) return body['data'] as T;
    throw const ServerException(message: 'Unexpected answer from the server.');
  }

  Future<void> dispose() => _signedOut.close();
}
