import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';

/// Device permissions asked for after sign-up (Figma: Location, Notification).
abstract class PermissionsRepository {
  /// Right(true) when granted.
  Future<Either<Failure, bool>> requestLocation();

  Future<Either<Failure, bool>> requestNotifications();
}
