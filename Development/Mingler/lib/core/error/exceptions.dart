/// Thrown inside the data layer only; repositories turn these into failures.
class ServerException implements Exception {
  const ServerException({
    required this.message,
    this.code,
    this.statusCode,
    this.fields = const {},
    this.details = const {},
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, String> fields;
  final Map<String, dynamic> details;
}

class NetworkException implements Exception {
  const NetworkException([this.message = 'Check your internet connection and try again.']);

  final String message;
}

class CacheException implements Exception {
  const CacheException([this.message = 'Could not read saved data.']);

  final String message;
}
