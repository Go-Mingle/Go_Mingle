/// What went wrong, as the presentation layer sees it. Repositories return
/// these inside `Left`; nothing throws across layers.
abstract class Failure {
  const Failure({required this.message});

  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// The API answered with an error.
class ServerFailure extends Failure {
  const ServerFailure({
    required super.message,
    this.code,
    this.statusCode,
    this.fields = const {},
  });

  /// The API's error code, e.g. `CODE_MISMATCH`.
  final String? code;
  final int? statusCode;

  /// Per-field messages for a form (`fields.phone`, `fields.interestIds`…).
  final Map<String, String> fields;
}

/// No connection, or the server could not be reached in time.
class NetworkFailure extends Failure {
  const NetworkFailure({required super.message});
}

/// Signed out, session expired, or the account is suspended.
class AuthFailure extends Failure {
  const AuthFailure({required super.message, this.code, this.reason});

  final String? code;

  /// Why the account was suspended, when it was.
  final String? reason;

  bool get isSuspended => code == 'ERR_ACCOUNT_SUSPENDED';
}

/// Something stored on the device could not be read or written.
class CacheFailure extends Failure {
  const CacheFailure({required super.message});
}

/// The device could not give its location (permission denied, service off).
class LocationFailure extends Failure {
  const LocationFailure({required super.message, this.isPermanentlyDenied = false});

  final bool isPermanentlyDenied;
}
