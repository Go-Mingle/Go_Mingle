import 'package:geolocator/geolocator.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';

class LocationDeniedException implements Exception {
  const LocationDeniedException({required this.isPermanent});

  final bool isPermanent;
}

class LocationOffException implements Exception {
  const LocationOffException();
}

/// The device position through geolocator.
class LocationDataSource {
  const LocationDataSource();

  Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const LocationOffException();
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) throw const LocationDeniedException(isPermanent: true);
    if (permission == LocationPermission.denied || permission == LocationPermission.unableToDetermine) {
      throw const LocationDeniedException(isPermanent: false);
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 12)),
      );
    } on Exception {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      throw const CacheException('Your location could not be read.');
    }
  }
}
