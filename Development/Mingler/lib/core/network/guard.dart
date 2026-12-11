import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/api_client.dart';

const _authCodes = {'ERR_TOKEN_INVALID', 'ERR_TOKEN_EXPIRED', 'REFRESH_FAILED', 'ERR_ACCOUNT_SUSPENDED', 'SIGNUP_EXPIRED'};

/// Maps a server exception to the failure the presentation layer shows.
Failure failureFromServer(ServerException e) {
  if (_authCodes.contains(e.code)) {
    return AuthFailure(message: e.message, code: e.code, reason: e.details['reason'] as String?);
  }
  return ServerFailure(message: e.message, code: e.code, statusCode: e.statusCode, fields: e.fields);
}

/// Runs a data-layer call and returns its result or the matching failure.
/// Used by every repository implementation so no exception leaves the data layer.
Future<Either<Failure, T>> guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on DioException catch (e) {
    final mapped = ApiClient.toException(e);
    if (mapped is ServerException) return Left(failureFromServer(mapped));
    return Left(NetworkFailure(message: (mapped as NetworkException).message));
  } on ServerException catch (e) {
    return Left(failureFromServer(e));
  } on NetworkException catch (e) {
    return Left(NetworkFailure(message: e.message));
  } on CacheException catch (e) {
    return Left(CacheFailure(message: e.message));
  } on FormatException {
    return const Left(ServerFailure(message: 'Unexpected answer from the server.'));
  // A malformed answer from the API shows as a type error while parsing.
  // ignore: avoid_catching_errors
  } on TypeError {
    return const Left(ServerFailure(message: 'Unexpected answer from the server.'));
  }
}
