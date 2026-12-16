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

/// The Mingler closed Google's account sheet.
class GoogleCancelledException implements Exception {
  const GoogleCancelledException();
}

/// The phone could not show Google's account sheet (no Google Play services,
/// or the app is not registered with Google yet).
class GoogleUnavailableException implements Exception {
  const GoogleUnavailableException([this.reason = '']);

  final String reason;
}
