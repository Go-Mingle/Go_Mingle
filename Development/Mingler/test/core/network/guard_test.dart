import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';

DioException _answer(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: 'auth/code');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  group('guard', () {
    test('returns Right on success', () async {
      final r = await guard(() async => 42);
      expect(r.getRight().toNullable(), 42);
    });

    test('returns Left<Failure> on exception: API errors keep code and fields', () async {
      final r = await guard<int>(
        () => throw _answer(422, {
          'success': false,
          'error': {
            'code': 'ERR_VALIDATION',
            'message': 'Please correct the highlighted fields.',
            'details': {
              'fields': {'phone': 'Enter a Pakistani mobile number.'},
            },
          },
        }),
      );
      final f = r.getLeft().toNullable();
      expect(f, isA<ServerFailure>());
      f as ServerFailure;
      expect(f.code, 'ERR_VALIDATION');
      expect(f.statusCode, 422);
      expect(f.fields, {'phone': 'Enter a Pakistani mobile number.'});
    });

    test('a suspended account becomes an AuthFailure with the reason', () async {
      final r = await guard<int>(
        () => throw _answer(403, {
          'error': {
            'code': 'ERR_ACCOUNT_SUSPENDED',
            'message': 'Your account is suspended.',
            'details': {'reason': 'Repeated late cancellations'},
          },
        }),
      );
      final f = r.getLeft().toNullable()! as AuthFailure;
      expect(f.isSuspended, isTrue);
      expect(f.reason, 'Repeated late cancellations');
    });

    test('no connection becomes a NetworkFailure', () async {
      final r = await guard<int>(
        () => throw DioException(requestOptions: RequestOptions(path: 'x'), type: DioExceptionType.connectionError),
      );
      expect(r.getLeft().toNullable(), isA<NetworkFailure>());
    });
  });
}
